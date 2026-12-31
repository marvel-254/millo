class User {
  const User({required this.id, required this.email});

  final int id;
  final String email;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      email: json['email'] as String,
    );
  }
}

class Mailbox {
  const Mailbox({
    required this.id,
    required this.imapHost,
    required this.imapPort,
    required this.imapUsername,
    required this.folder,
    required this.smtpHost,
    required this.smtpPort,
    required this.smtpUsername,
    this.lastSyncedAt,
  });

  final int id;
  final String imapHost;
  final int imapPort;
  final String imapUsername;
  final String folder;
  final String smtpHost;
  final int smtpPort;
  final String smtpUsername;
  final DateTime? lastSyncedAt;

  factory Mailbox.fromJson(Map<String, dynamic> json) {
    return Mailbox(
      id: json['id'] as int,
      imapHost: json['imap_host'] as String,
      imapPort: json['imap_port'] as int,
      imapUsername: json['imap_username'] as String,
      folder: json['folder'] as String,
      smtpHost: json['smtp_host'] as String,
      smtpPort: json['smtp_port'] as int,
      smtpUsername: json['smtp_username'] as String,
      lastSyncedAt: json['last_synced_at'] == null
          ? null
          : DateTime.parse(json['last_synced_at'] as String),
    );
  }
}

class MailboxDraft {
  const MailboxDraft({
    required this.imapHost,
    required this.imapPort,
    required this.imapUsername,
    required this.imapPassword,
    this.imapSsl = true,
    this.folder = 'INBOX',
    required this.smtpHost,
    required this.smtpPort,
    required this.smtpUsername,
    required this.smtpPassword,
    this.smtpSsl = false,
    this.smtpStarttls = true,
  });

  final String imapHost;
  final int imapPort;
  final String imapUsername;
  final String imapPassword;
  final bool imapSsl;
  final String folder;
  final String smtpHost;
  final int smtpPort;
  final String smtpUsername;
  final String smtpPassword;
  final bool smtpSsl;
  final bool smtpStarttls;

  Map<String, dynamic> toJson() {
    return {
      'imap_host': imapHost,
      'imap_port': imapPort,
      'imap_username': imapUsername,
      'imap_password': imapPassword,
      'imap_ssl': imapSsl,
      'folder': folder,
      'smtp_host': smtpHost,
      'smtp_port': smtpPort,
      'smtp_username': smtpUsername,
      'smtp_password': smtpPassword,
      'smtp_ssl': smtpSsl,
      'smtp_starttls': smtpStarttls,
    };
  }
}

class SyncResult {
  const SyncResult({required this.threads, required this.newMessages});

  final int threads;
  final int newMessages;

  factory SyncResult.fromJson(Map<String, dynamic> json) {
    return SyncResult(
      threads: json['threads'] as int,
      newMessages: json['new_messages'] as int,
    );
  }
}