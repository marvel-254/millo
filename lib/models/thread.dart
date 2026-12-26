class Message {
  const Message({
    required this.body,
    required this.fromMe,
    this.time = 'Just now',
  });

  final String body;
  final bool fromMe;
  final String time;
}

class Thread {
  Thread({
    required this.id,
    required this.senderName,
    required this.subject,
    required this.time,
    required this.unread,
    required this.messages,
  });

  final String id;
  final String senderName;
  final String subject;
  String time;
  bool unread;
  List<Message> messages;

  String get initial => senderName.substring(0, 1).toUpperCase();

  String get preview => messages.last.body;

  void reply(String body) {
    messages = [...messages, Message(body: body, fromMe: true)];
    unread = false;
    time = 'Just now';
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