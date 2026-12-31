class Message {
  const Message({
    required this.body,
    required this.fromMe,
    this.time = 'Just now',
    this.fromEmail = '',
    this.messageId,
    this.inReplyTo,
  });

  final String body;
  final bool fromMe;
  final String time;
  final String fromEmail;
  final String? messageId;
  final String? inReplyTo;
}

class Thread {
  Thread({
    required this.id,
    required this.senderName,
    required this.subject,
    required this.time,
    required this.unread,
    required this.messages,
    this.senderEmail = '',
    DateTime? dateTime,
    this.hasAttachments = false,
    this.messageId,
    this.inReplyTo,
  }) : dateTime = dateTime ?? DateTime.fromMillisecondsSinceEpoch(0);

  final String id;
  final String senderName;
  final String senderEmail;
  final String subject;
  String time;
  bool unread;
  List<Message> messages;
  DateTime dateTime;
  final bool hasAttachments;
  final String? messageId;
  final String? inReplyTo;

  String get initial => senderName.substring(0, 1).toUpperCase();

  String get preview => messages.last.body;

  void reply(String body) {
    messages = [...messages, Message(body: body, fromMe: true)];
    unread = false;
    time = 'Just now';
    dateTime = DateTime.now();
  }
}

class Draft {
  Draft({
    required this.id,
    required this.threadId,
    required this.recipient,
    required this.subject,
    required this.body,
  });

  final String id;
  final String threadId;
  final String recipient;
  final String subject;
  final String body;
}