import 'package:millo_app/models/thread.dart';

class ThreadInsight {
  const ThreadInsight({
    required this.summary,
    required this.priority,
    required this.actionItems,
    required this.keyPoints,
    this.meeting,
    this.spam = false,
    this.spamReason = '',
  });

  final String summary;
  final String priority;
  final List<String> actionItems;
  final List<String> keyPoints;
  final MeetingInfo? meeting;
  final bool spam;
  final String spamReason;

  static const List<String> validPriorities = ['low', 'normal', 'high', 'urgent'];

  factory ThreadInsight.fromJson(Map<String, dynamic> json) {
    final priority = (json['priority'] ?? 'normal')
        .toString()
        .toLowerCase();
    return ThreadInsight(
      summary: (json['summary'] ?? '').toString().trim(),
      priority: validPriorities.contains(priority) ? priority : 'normal',
      actionItems: _stringList(json['actionItems']),
      keyPoints: _stringList(json['keyPoints']),
      meeting: _meeting(json['meeting']),
      spam: json['spam'] == true,
      spamReason: (json['spamReason'] ?? '').toString().trim(),
    );
  }

  factory ThreadInsight.fromBackendJson(Map<String, dynamic> json) {
    final priority = (json['priority'] ?? 'normal')
        .toString()
        .toLowerCase();
    return ThreadInsight(
      summary: (json['summary'] ?? '').toString().trim(),
      priority: validPriorities.contains(priority) ? priority : 'normal',
      actionItems: _stringList(json['action_items'] ?? json['actionItems']),
      keyPoints: _stringList(json['key_points'] ?? json['keyPoints']),
      meeting: _meeting(json['meeting']),
      spam: json['spam'] == true,
      spamReason:
          (json['spam_reason'] ?? json['spamReason'] ?? '').toString().trim(),
    );
  }
}

class MeetingInfo {
  const MeetingInfo({
    this.title = '',
    this.when = '',
    this.attendees = const [],
    this.notes = '',
  });

  final String title;
  final String when;
  final List<String> attendees;
  final String notes;

  bool get isEmpty => title.isEmpty && when.isEmpty && notes.isEmpty;

  factory MeetingInfo.fromJson(Map<String, dynamic> json) {
    return MeetingInfo(
      title: (json['title'] ?? '').toString(),
      when: (json['when'] ?? '').toString(),
      attendees: _stringList(json['attendees']),
      notes: (json['notes'] ?? '').toString(),
    );
  }
}

MeetingInfo? _meeting(Object? value) {
  if (value == null) return null;
  if (value is Map<String, dynamic>) return MeetingInfo.fromJson(value);
  if (value is Map) {
    return MeetingInfo.fromJson(
      value.map((key, item) => MapEntry(key.toString(), item)),
    );
  }
  return null;
}

List<String> _stringList(Object? value) {
  if (value is List) {
    return value.map((item) => item.toString()).where((item) => item.isNotEmpty).toList();
  }
  if (value is String && value.trim().isNotEmpty) return [value];
  return const [];
}

class AnalyzedThread {
  const AnalyzedThread({required this.thread, required this.insight});

  final Thread thread;
  final ThreadInsight insight;
}

class InboxInsight {
  const InboxInsight({required this.items});

  final List<AnalyzedThread> items;

  List<AnalyzedThread> get prioritized {
    final ordered = [...items];
    ordered.sort((a, b) {
      final byPriority = _priorityRank(a.insight.priority)
          .compareTo(_priorityRank(b.insight.priority));
      if (byPriority != 0) return byPriority;
      return a.thread.dateTime.compareTo(b.thread.dateTime);
    });
    return ordered;
  }

  static int _priorityRank(String priority) {
    return switch (priority) {
      'urgent' => 0,
      'high' => 1,
      'normal' => 2,
      'low' => 3,
      _ => 4,
    };
  }
}

class EmailDraft {
  const EmailDraft({required this.subject, required this.body});

  final String subject;
  final String body;
}

class SearchResult {
  const SearchResult({
    required this.thread,
    required this.score,
    required this.semantic,
  });

  final Thread thread;
  final double score;
  final bool semantic;
}