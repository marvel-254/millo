import 'package:flutter/foundation.dart';

import '../models/mailbox.dart';
import '../models/thread.dart';
import '../services/millo_api.dart';

class MailStore extends ChangeNotifier {
  MailStore(this.api);

  final MilloApi api;

  Mailbox? mailbox;
  List<Thread> _threads = <Thread>[];
  List<Draft> drafts = <Draft>[];

  bool bootstrapped = false;
  bool loading = false;
  String? error;

  int _draftSeq = 0;

  List<Thread> get threads => List.unmodifiable(_threads);
  int get unreadCount => _threads.where((thread) => thread.unread).length;

  Future<void> bootstrap() async {
    if (bootstrapped) return;
    bootstrapped = true;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final mailboxes = await api.listMailboxes();
      mailbox = mailboxes.isEmpty ? null : mailboxes.first;
      if (mailbox != null) await _loadThreads();
    } catch (exception) {
      error = _message(exception);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> _loadThreads() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final threads = await api.listThreads();
      _threads = threads;
    } catch (exception) {
      error = _message(exception);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadThreads() {
    if (mailbox == null) return Future<void>.value();
    return _loadThreads();
  }

  Future<Mailbox> connectMailbox(MailboxDraft draft) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      mailbox = await api.connectMailbox(draft);
      await _loadThreads();
    } catch (exception) {
      error = _message(exception);
      loading = false;
      notifyListeners();
      throw ApiException(_message(exception));
    }
    loading = false;
    notifyListeners();
    return mailbox!;
  }

  Future<void> syncNow() async {
    if (mailbox == null) return;
    loading = true;
    error = null;
    notifyListeners();
    try {
      await api.syncMailbox(mailbox!.id);
      await _loadThreads();
    } catch (exception) {
      error = _message(exception);
    }
    loading = false;
    notifyListeners();
  }

  Thread? findThread(String id) {
    for (final thread in threads) {
      if (thread.id == id) return thread;
    }
    return null;
  }

  Future<Thread> loadThread(String id) async {
    final threadId = int.parse(id);
    final thread = await api.getThread(threadId);
    _replace(thread);
    return thread;
  }

  Future<Thread> reply(String id, String body) async {
    final thread = findThread(id);
    if (thread == null) {
      throw const ApiException('This thread is no longer available.');
    }
    final sent = await api.replyThread(int.parse(id), body);
    thread.reply(sent.body);
    thread.unread = false;
    thread.time = sent.time;
    thread.dateTime = DateTime.now();
    notifyListeners();
    return thread;
  }

  Future<void> markRead(String id) async {
    final thread = findThread(id);
    if (thread == null) return;
    thread.unread = false;
    notifyListeners();
    try {
      await api.markThreadRead(int.parse(id));
    } catch (_) {
      // The thread is already visible as read locally; a failed sync does
      // not need to block the user from reading the conversation.
    }
  }

  void saveDraft({
    required String threadId,
    required String recipient,
    required String subject,
    required String body,
  }) {
    drafts.add(
      Draft(
        id: 'draft-${++_draftSeq}',
        threadId: threadId,
        recipient: recipient,
        subject: subject,
        body: body,
      ),
    );
    notifyListeners();
  }

  void discardDraft(String id) {
    drafts.removeWhere((draft) => draft.id == id);
    notifyListeners();
  }

  void _replace(Thread thread) {
    final index = _threads.indexWhere((item) => item.id == thread.id);
    if (index >= 0) {
      _threads[index] = thread;
    } else {
      _threads.add(thread);
    }
    notifyListeners();
  }

  String _message(Object exception) {
    if (exception is ApiException) return exception.message;
    return 'Something went wrong. Please try again.';
  }
}