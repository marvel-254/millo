import 'dart:convert';
import 'dart:math';

import 'package:millo_app/models/ai_insight.dart';
import 'package:millo_app/models/thread.dart';
import 'package:millo_app/services/ai_service.dart';
import 'package:millo_app/services/millo_api.dart';
import 'package:millo_app/state/app_settings.dart';

class MilloAi {
  MilloAi({AiService? aiService, this.api})
      : _ai = aiService ?? AiService();

  final AiService _ai;
  final MilloApi? api;

  Future<ThreadInsight> analyzeThread({
    required AppSettings settings,
    required Thread thread,
  }) async {
    if (api != null) {
      return api!.analyzeThread(int.parse(thread.id));
    }
    final raw = await _complete(
      settings,
      _analysisSystemPrompt,
      _analysisUserPrompt(thread),
    );
    return ThreadInsight.fromJson(_extractJson(raw));
  }

  Future<InboxInsight> analyzeInbox({
    required AppSettings settings,
    required List<Thread> threads,
    int limit = 10,
  }) async {
    if (api != null) {
      final items = <AnalyzedThread>[];
      for (final thread in threads.take(limit)) {
        try {
          final insight = await api!.analyzeThread(int.parse(thread.id));
          items.add(AnalyzedThread(thread: thread, insight: insight));
        } catch (_) {
          // Keep the rest of the inbox usable when one thread is too large or
          // the provider returns a bad response.
        }
      }
      return InboxInsight(items: items);
    }
    final selected = threads.take(limit).toList();
    final items = <AnalyzedThread>[];
    for (final thread in selected) {
      try {
        final insight = await analyzeThread(settings: settings, thread: thread);
        items.add(AnalyzedThread(thread: thread, insight: insight));
      } catch (_) {
        // Keep the rest of the inbox usable when one thread is too large or
        // the provider returns a bad response.
      }
    }
    return InboxInsight(items: items);
  }

  Future<String> chat({
    required AppSettings settings,
    required String message,
  }) {
    if (api != null) return api!.chat(message);
    return _complete(
      settings,
      'You are Millo, a concise email assistant. Answer in plain text, '
          'keep it short, and do not invent email details.',
      message,
    );
  }

  Future<String> smartReply({
    required AppSettings settings,
    required Thread thread,
    String instructions = '',
  }) async {
    if (api != null) {
      return api!.draftReply(
        int.parse(thread.id),
        instructions: instructions,
      );
    }
    final raw = await _complete(
      settings,
      _replySystemPrompt,
      _replyUserPrompt(thread, instructions),
    );
    return raw.trim();
  }

  Future<EmailDraft> composeEmail({
    required AppSettings settings,
    required String instructions,
    String recipient = '',
    String subject = '',
  }) async {
    if (api != null) {
      return api!.composeEmail(
        instructions: instructions,
        recipient: recipient,
        subject: subject,
      );
    }
    final raw = await _complete(
      settings,
      _composeSystemPrompt,
      _composeUserPrompt(instructions, recipient, subject),
    );
    final json = _extractJson(raw);
    return EmailDraft(
      subject: (json['subject'] ?? '').toString().trim(),
      body: (json['body'] ?? '').toString().trim(),
    );
  }

  Future<List<SearchResult>> searchThreads({
    required AppSettings settings,
    required List<Thread> threads,
    required String query,
  }) async {
    final normalized = query.trim();
    if (normalized.isEmpty) return [];

    List<double>? queryVector;
    try {
      queryVector = await _embed(settings, normalized);
    } catch (_) {
      return _keywordSearch(threads, normalized);
    }

    final results = <SearchResult>[];
    for (final thread in threads.take(100)) {
      try {
        final vector = await _embed(settings, _searchText(thread));
        final score = _cosine(queryVector, vector);
        if (score > 0) {
          results.add(SearchResult(thread: thread, score: score, semantic: true));
        }
      } catch (_) {
        // Skip individual embeddings that fail.
      }
    }

    if (results.isEmpty) return _keywordSearch(threads, normalized);
    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }

  Future<String> _complete(
    AppSettings settings,
    String system,
    String user,
  ) async {
    if (settings.aiApiKey.trim().isEmpty) {
      throw const AiException('Add an AI API key in Settings to use Millo.');
    }
    try {
      final memory = settings.aiMemory.trim();
      final fullSystem = memory.isEmpty ? system : '$system\n\nUser preferences: $memory';
      return await _ai.complete(
        endpoint: settings.aiBaseUrl,
        apiKey: settings.aiApiKey.trim(),
        model: settings.aiModel.trim(),
        messages: [
          {'role': 'system', 'content': fullSystem},
          {'role': 'user', 'content': user},
        ],
      );
    } on AiException {
      rethrow;
    } catch (_) {
      throw const AiException('Millo could not reach the AI provider.');
    }
  }

  Future<List<double>> _embed(AppSettings settings, String text) async {
    if (settings.aiApiKey.trim().isEmpty) {
      throw const AiException('Add an AI API key in Settings to use Millo.');
    }
    return _ai.embed(
      endpoint: settings.aiBaseUrl,
      apiKey: settings.aiApiKey.trim(),
      model: settings.aiEmbeddingModel.trim(),
      input: text,
    );
  }

  String _threadContext(Thread thread) {
    final buffer = StringBuffer()
      ..writeln('From: ${thread.senderName} <${thread.senderEmail}>')
      ..writeln('Subject: ${thread.subject}')
      ..writeln('Unread: ${thread.unread}');
    for (final message in thread.messages.take(20)) {
      buffer.writeln(
        '${message.fromMe ? 'Millo' : message.fromEmail}: ${message.body}',
      );
    }
    return _truncate(buffer.toString(), 12000);
  }

  String _analysisUserPrompt(Thread thread) {
    return 'Analyze this email thread.\n\n${_threadContext(thread)}';
  }

  String _replyUserPrompt(Thread thread, String instructions) {
    final extra = instructions.trim().isEmpty ? '' : '\nUser instructions: ${instructions.trim()}';
    return 'Write a reply to this thread.$extra\n\n${_threadContext(thread)}';
  }

  String _composeUserPrompt(
    String instructions,
    String recipient,
    String subject,
  ) {
    final parts = <String>['Instructions: ${instructions.trim()}'];
    if (recipient.trim().isNotEmpty) parts.add('Recipient: ${recipient.trim()}');
    if (subject.trim().isNotEmpty) parts.add('Subject: ${subject.trim()}');
    return parts.join('\n');
  }

  String _searchText(Thread thread) {
    final buffer = StringBuffer()
      ..writeln('${thread.senderName} ${thread.senderEmail}')
      ..writeln(thread.subject);
    for (final message in thread.messages.take(8)) {
      buffer.writeln(message.body);
    }
    return _truncate(buffer.toString(), 4000);
  }

  static final String _analysisSystemPrompt = '''
You are Millo, an email intelligence layer. Read the thread and return one JSON object only, no markdown and no commentary.

Use these exact keys:
{
  "summary": "short plain-language summary",
  "priority": "low" | "normal" | "high" | "urgent",
  "actionItems": ["..."],
  "keyPoints": ["..."],
  "meeting": null or {"title":"","when":"","attendees":[],"notes":""},
  "spam": false,
  "spamReason": ""
}

Rules:
- Do not invent dates, people, or commitments.
- Action items should be concrete and short.
- A meeting is present only when the email asks to schedule, confirms a meeting, or names a date/time and attendees.
- Mark spam only for obvious phishing, malware, or bulk unwanted mail. Do not mark normal business email as spam.
- Keep summary under 400 characters.
''';

  static final String _replySystemPrompt = '''
You are Millo, an email assistant. Write a concise, natural reply in plain text.
Do not include a subject line, greeting signature, or commentary. Do not invent facts.
If the thread needs information that is missing, ask one short question.
Return only the reply body.
''';

  static final String _composeSystemPrompt = '''
You are Millo, an email writing assistant. Return one JSON object only:
{"subject":"...","body":"..."}
Write a clear, concise email. Do not invent facts. If the subject is not provided, create a useful one.
''';

  String _truncate(String value, int max) {
    if (value.length <= max) return value;
    return '${value.substring(0, max)}...';
  }

  Map<String, dynamic> _extractJson(String raw) {
    var text = raw.trim();
    if (text.startsWith('```')) {
      text = text.replaceFirst(RegExp(r'^```[a-zA-Z]*\n'), '');
      text = text.replaceFirst(RegExp(r'\n```$'), '');
    }
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start < 0 || end <= start) {
      throw const AiException('AI response was not a JSON object.');
    }
    try {
      final decoded = jsonDecode(text.substring(start, end + 1));
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      // Fall through to the error below.
    }
    throw const AiException('AI response was not valid JSON.');
  }

  List<SearchResult> _keywordSearch(List<Thread> threads, String query) {
    final terms = query.toLowerCase().split(RegExp(r'\s+')).where((term) => term.length > 1).toList();
    final results = <SearchResult>[];
    for (final thread in threads) {
      final text = _searchText(thread).toLowerCase();
      var score = 0.0;
      for (final term in terms) {
        if (text.contains(term)) score += 1;
      }
      if (score > 0) results.add(SearchResult(thread: thread, score: score, semantic: false));
    }
    results.sort((a, b) => b.score.compareTo(a.score));
    return results;
  }

  double _cosine(List<double> a, List<double> b) {
    final length = min(a.length, b.length);
    if (length == 0) return 0;
    var dot = 0.0;
    var normA = 0.0;
    var normB = 0.0;
    for (var i = 0; i < length; i++) {
      dot += a[i] * b[i];
      normA += a[i] * a[i];
      normB += b[i] * b[i];
    }
    if (normA == 0 || normB == 0) return 0;
    return dot / (sqrt(normA) * sqrt(normB));
  }
}