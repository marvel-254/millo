import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../models/ai_insight.dart';
import '../models/mailbox.dart';
import '../models/thread.dart';

class ApiException implements Exception {
  const ApiException(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract class MilloApi {
  Future<void> restoreSession();

  Future<void> signIn({required String email, required String password});

  Future<void> signUp({required String email, required String password});

  Future<void> logout();

  User? get currentUser;

  Future<List<Mailbox>> listMailboxes();

  Future<Mailbox> connectMailbox(MailboxDraft draft);

  Future<SyncResult> syncMailbox(int mailboxId);

  Future<List<Thread>> listThreads({String? query});

  Future<Thread> getThread(int threadId);

  Future<void> markThreadRead(int threadId);

  Future<Message> replyThread(int threadId, String body);

  Future<ThreadInsight> analyzeThread(int threadId);

  Future<String> draftReply(int threadId, {String instructions = ''});

  Future<String> chat(String message);

  Future<EmailDraft> composeEmail({
    required String instructions,
    String recipient = '',
    String subject = '',
  });
}

class HttpMilloApi implements MilloApi {
  HttpMilloApi({
    http.Client? client,
    String? baseUrl,
    FlutterSecureStorage? storage,
  })  : _client = client ?? http.Client(),
        _baseUrl = baseUrl ?? defaultBaseUrl,
        _storage = storage ?? const FlutterSecureStorage();

  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://millo-api.onrender.com',
  );

  static const String _tokenKey = 'millo_auth_token';

  final http.Client _client;
  final String _baseUrl;
  final FlutterSecureStorage _storage;

  String? _token;
  User? _currentUser;

  @override
  User? get currentUser => _currentUser;

  @override
  Future<void> restoreSession() async {
    final stored = await _storage.read(key: _tokenKey);
    if (stored == null || stored.isEmpty) return;
    _token = stored;
    try {
      final data = await _getMap('/api/auth/me');
      _currentUser = User.fromJson(data);
    } catch (_) {
      _token = null;
      _currentUser = null;
      await _storage.delete(key: _tokenKey);
    }
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    final data = await _request('POST', '/api/auth/login', body: {
      'email': email,
      'password': password,
    });
    _applySession(data);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    final data = await _request('POST', '/api/auth/signup', body: {
      'email': email,
      'password': password,
    });
    _applySession(data);
  }

  @override
  Future<void> logout() async {
    _token = null;
    _currentUser = null;
    await _storage.delete(key: _tokenKey);
  }

  @override
  Future<List<Mailbox>> listMailboxes() async {
    final data = await _request('GET', '/api/mailboxes');
    return (data as List<dynamic>).map((item) {
      return Mailbox.fromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  @override
  Future<Mailbox> connectMailbox(MailboxDraft draft) async {
    final data = await _request('POST', '/api/mailboxes', body: draft.toJson());
    return Mailbox.fromJson(data);
  }

  @override
  Future<SyncResult> syncMailbox(int mailboxId) async {
    final data = await _request('POST', '/api/mailboxes/$mailboxId/sync');
    return SyncResult.fromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<List<Thread>> listThreads({String? query}) async {
    final path = query == null || query.trim().isEmpty
        ? '/api/threads'
        : '/api/threads?q=${Uri.encodeComponent(query.trim())}';
    final data = await _request('GET', path);
    return (data as List<dynamic>).map((item) {
      return _threadFromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
  }

  @override
  Future<Thread> getThread(int threadId) async {
    final data = await _request('GET', '/api/threads/$threadId');
    return _detailFromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<void> markThreadRead(int threadId) async {
    await _request('POST', '/api/threads/$threadId/read');
  }

  @override
  Future<Message> replyThread(int threadId, String body) async {
    final data = await _request(
      'POST',
      '/api/threads/$threadId/reply',
      body: {'body': body},
    );
    return _messageFromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<ThreadInsight> analyzeThread(int threadId) async {
    final data = await _request(
      'POST',
      '/api/ai/analyze-thread',
      body: {'thread_id': threadId},
    );
    return ThreadInsight.fromBackendJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  @override
  Future<String> draftReply(int threadId, {String instructions = ''}) async {
    final data = await _request(
      'POST',
      '/api/ai/reply',
      body: {'thread_id': threadId, 'instructions': instructions},
    );
    return data['body'] as String;
  }

  @override
  Future<String> chat(String message) async {
    final data = await _request(
      'POST',
      '/api/ai/chat',
      body: {'message': message},
    );
    return data['reply'] as String;
  }

  @override
  Future<EmailDraft> composeEmail({
    required String instructions,
    String recipient = '',
    String subject = '',
  }) async {
    final data = await _request(
      'POST',
      '/api/ai/compose',
      body: {
        'instructions': instructions,
        'recipient': recipient,
        'subject': subject,
      },
    );
    return EmailDraft(
      subject: data['subject'] as String? ?? '',
      body: data['body'] as String? ?? '',
    );
  }

  void _applySession(Map<String, dynamic> data) {
    _token = data['token'] as String;
    _currentUser = User.fromJson(Map<String, dynamic>.from(data['user'] as Map));
  }

  Future<dynamic> _request(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('$_baseUrl$path');
    final headers = <String, String>{
      'Accept': 'application/json',
      'Content-Type': 'application/json',
    };
    if (_token != null) headers['Authorization'] = 'Bearer $_token';

    final request = http.Request(method, uri)..headers.addAll(headers);
    if (body != null) request.body = jsonEncode(body);

    final streamed = await _client
        .send(request)
        .timeout(const Duration(seconds: 25));
    final response = await http.Response.fromStream(streamed);
    final decoded = _decode(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      if (response.statusCode == 401) {
        _token = null;
        _currentUser = null;
        await _storage.delete(key: _tokenKey);
      }
      throw ApiException(_errorMessage(decoded, response.statusCode));
    }

    return decoded;
  }

  Future<Map<String, dynamic>> _getMap(String path) async {
    final data = await _request('GET', path);
    return Map<String, dynamic>.from(data as Map);
  }

  dynamic _decode(String raw) {
    if (raw.isEmpty) return null;
    try {
      return jsonDecode(raw);
    } catch (_) {
      return raw;
    }
  }

  String _errorMessage(dynamic decoded, int statusCode) {
    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      if (detail is List) {
        return detail
            .map((item) => item is Map ? item['msg']?.toString() ?? '' : '$item')
            .join('\n');
      }
      final message = decoded['message'];
      if (message is String && message.isNotEmpty) return message;
    }
    return 'Request failed with status $statusCode.';
  }

  Thread _threadFromJson(Map<String, dynamic> json) {
    final dateTime = DateTime.parse(json['last_message_at'] as String);
    final fromName = (json['from_name'] as String?)?.trim();
    final fromEmail = json['from_email'] as String? ?? '';
    return Thread(
      id: '${json['id']}',
      senderName: fromName != null && fromName.isNotEmpty
          ? fromName
          : (fromEmail.isEmpty ? 'Unknown sender' : fromEmail),
      senderEmail: fromEmail,
      subject: json['subject'] as String? ?? '(no subject)',
      time: formatThreadTime(dateTime),
      unread: json['unread'] == true,
      messages: const [],
      dateTime: dateTime,
      hasAttachments: json['has_attachments'] == true,
    );
  }

  Thread _detailFromJson(Map<String, dynamic> json) {
    final thread = _threadFromJson(json);
    final messages = json['messages'] as List<dynamic>? ?? const [];
    thread.messages = messages.map((item) {
      return _messageFromJson(Map<String, dynamic>.from(item as Map));
    }).toList();
    return thread;
  }

  Message _messageFromJson(Map<String, dynamic> json) {
    final sentAt = DateTime.parse(json['sent_at'] as String);
    return Message(
      body: json['body'] as String? ?? '',
      fromMe: json['from_me'] == true,
      time: formatMessageTime(sentAt),
      fromEmail: json['from_email'] as String? ?? '',
    );
  }
}

String formatThreadTime(DateTime value) {
  final local = value.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(local.year, local.month, local.day);
  final days = today.difference(target).inDays;

  if (days == 0) {
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
  if (days == 1) return 'Yesterday';
  if (days < 7) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[local.weekday - 1];
  }
  return '${local.day} ${_monthName(local.month)}';
}

String formatMessageTime(DateTime value) {
  final local = value.toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(local.year, local.month, local.day);
  final days = today.difference(target).inDays;

  if (days == 0) {
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
  if (days == 1) return 'Yesterday';
  return '${_monthName(local.month)} ${local.day}';
}

String _monthName(int month) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return months[month - 1];
}