import 'package:flutter/foundation.dart';

import '../data/mock_threads.dart';
import '../models/thread.dart';

class ThreadStore extends ChangeNotifier {
  ThreadStore([List<Thread>? seeds]) : _threads = List<Thread>.of(seeds ?? mockThreads);

  final List<Thread> _threads;
  final List<Draft> _drafts = [];
  int _draftSeq = 0;

  List<Thread> get threads => List.unmodifiable(_threads);
  List<Draft> get drafts => List.unmodifiable(_drafts);
  int get unreadCount => _threads.where((t) => t.unread).length;

  Thread? findThread(String id) {
    for (final thread in _threads) {
      if (thread.id == id) return thread;
    }
    return null;
  }

  void markRead(String id) {
    final thread = findThread(id);
    if (thread == null || !thread.unread) return;
    thread.unread = false;
    notifyListeners();
  }

  void reply(String id, String body) {
    final thread = findThread(id);
    if (thread == null) return;
    thread.reply(body);
    notifyListeners();
  }

  void saveDraft({
    required String threadId,
    required String recipient,
    required String subject,
    required String body,
  }) {
    _drafts.add(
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
    _drafts.removeWhere((draft) => draft.id == id);
    notifyListeners();
  }
}