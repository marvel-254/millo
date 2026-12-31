import 'package:millo_app/models/ai_insight.dart';
import 'package:millo_app/models/mailbox.dart';
import 'package:millo_app/models/thread.dart';
import 'package:millo_app/services/millo_api.dart';

class FakeMilloApi implements MilloApi {
  FakeMilloApi({List<Thread>? threads})
      : _threads = threads ?? _seedThreads();

  final List<Thread> _threads;
  @override
  User? currentUser;
  int signInCalls = 0;
  String? lastEmail;

  static Mailbox _mailbox() {
    return const Mailbox(
      id: 1,
      imapHost: 'imap.example.com',
      imapPort: 993,
      imapUsername: 'maya@millo.app',
      folder: 'INBOX',
      smtpHost: 'smtp.example.com',
      smtpPort: 587,
      smtpUsername: 'maya@millo.app',
    );
  }

  static List<Thread> _seedThreads() {
    return [
      Thread(
        id: '1',
        senderName: 'Sam Rivera',
        senderEmail: 'sam@example.com',
        subject: 'Lease renewal: Suite 4B',
        time: '10:42',
        unread: true,
        dateTime: DateTime.now(),
        messages: const [
          Message(body: 'Please sign the updated lease.', fromMe: false, time: '9:12'),
          Message(body: 'I will review it tonight.', fromMe: true, time: '9:20'),
        ],
      ),
      Thread(
        id: '2',
        senderName: 'Hannah Brooks',
        senderEmail: 'hannah@example.com',
        subject: 'Re: Team lunch next Tuesday',
        time: '9:18',
        unread: true,
        dateTime: DateTime.now(),
        messages: const [
          Message(body: 'The kitchen is confirmed.', fromMe: false, time: '8:40'),
          Message(body: 'That works.', fromMe: true, time: '8:52'),
        ],
      ),
    ];
  }

  @override
  Future<void> restoreSession() async {
    currentUser = null;
  }

  @override
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    if (password.isEmpty) {
      throw const ApiException('Enter your email and password.');
    }
    signInCalls += 1;
    lastEmail = email;
    currentUser = User(id: 1, email: email);
  }

  @override
  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    if (password.isEmpty) {
      throw const ApiException('Enter your email and password.');
    }
    signInCalls += 1;
    lastEmail = email;
    currentUser = User(id: 1, email: email);
  }

  @override
  Future<void> logout() async {
    currentUser = null;
  }

  @override
  Future<List<Mailbox>> listMailboxes() async => [_mailbox()];

  @override
  Future<Mailbox> connectMailbox(MailboxDraft draft) async => _mailbox();

  @override
  Future<SyncResult> syncMailbox(int mailboxId) async =>
      const SyncResult(threads: 2, newMessages: 0);

  @override
  Future<List<Thread>> listThreads({String? query}) async {
    final needle = query?.toLowerCase().trim() ?? '';
    if (needle.isEmpty) return List<Thread>.from(_threads);
    return _threads.where((thread) {
      return thread.subject.toLowerCase().contains(needle) ||
          thread.senderName.toLowerCase().contains(needle);
    }).toList();
  }

  @override
  Future<Thread> getThread(int threadId) async {
    return _threads.firstWhere((thread) => thread.id == threadId.toString());
  }

  @override
  Future<void> markThreadRead(int threadId) async {
    final thread = _threads.firstWhere((item) => item.id == threadId.toString());
    thread.unread = false;
  }

  @override
  Future<Message> replyThread(int threadId, String body) async {
    return Message(body: body, fromMe: true, time: 'Just now');
  }

  @override
  Future<ThreadInsight> analyzeThread(int threadId) async {
    return ThreadInsight(
      summary: 'Mock summary for thread $threadId.',
      priority: 'normal',
      actionItems: const [],
      keyPoints: const [],
    );
  }

  @override
  Future<String> draftReply(int threadId, {String instructions = ''}) async {
    return 'Mock reply for thread $threadId.';
  }

  @override
  Future<String> chat(String message) async => 'Mock chat: $message';

  @override
  Future<EmailDraft> composeEmail({
    required String instructions,
    String recipient = '',
    String subject = '',
  }) async {
    return EmailDraft(
      subject: 'Mock subject',
      body: 'Mock body for: $instructions',
    );
  }
}