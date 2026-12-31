import 'package:flutter/material.dart';

import 'package:millo_app/models/mailbox.dart';
import 'package:millo_app/services/millo_api.dart';
import 'package:millo_app/state/mail_store.dart';
import 'package:millo_app/theme/phosphor.dart';
import 'package:millo_app/widgets/ambient_background.dart';
import 'package:millo_app/widgets/glass_card.dart';

class ConnectMailboxScreen extends StatefulWidget {
  const ConnectMailboxScreen({
    super.key,
    required this.store,
    this.onConnected,
    this.replaceExisting = false,
  });

  final MailStore store;
  final VoidCallback? onConnected;
  final bool replaceExisting;

  @override
  State<ConnectMailboxScreen> createState() => _ConnectMailboxScreenState();
}

class _ConnectMailboxScreenState extends State<ConnectMailboxScreen> {
  final _imapHost = TextEditingController(text: 'imap.example.com');
  final _imapPort = TextEditingController(text: '993');
  final _imapUsername = TextEditingController();
  final _imapPassword = TextEditingController();
  final _smtpHost = TextEditingController(text: 'smtp.example.com');
  final _smtpPort = TextEditingController(text: '587');
  final _smtpUsername = TextEditingController();
  final _smtpPassword = TextEditingController();

  bool _imapSsl = true;
  bool _smtpStarttls = true;
  bool _submitting = false;

  @override
  void dispose() {
    _imapHost.dispose();
    _imapPort.dispose();
    _imapUsername.dispose();
    _imapPassword.dispose();
    _smtpHost.dispose();
    _smtpPort.dispose();
    _smtpUsername.dispose();
    _smtpPassword.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting) return;
    if (_imapHost.text.trim().isEmpty ||
        _imapUsername.text.trim().isEmpty ||
        _imapPassword.text.isEmpty ||
        _smtpHost.text.trim().isEmpty ||
        _smtpUsername.text.trim().isEmpty ||
        _smtpPassword.text.isEmpty) {
      _show('Fill in every mailbox field.');
      return;
    }

    setState(() => _submitting = true);
    try {
      await widget.store.connectMailbox(
        MailboxDraft(
          imapHost: _imapHost.text.trim(),
          imapPort: int.tryParse(_imapPort.text) ?? 993,
          imapUsername: _imapUsername.text.trim(),
          imapPassword: _imapPassword.text,
          imapSsl: _imapSsl,
          smtpHost: _smtpHost.text.trim(),
          smtpPort: int.tryParse(_smtpPort.text) ?? 587,
          smtpUsername: _smtpUsername.text.trim(),
          smtpPassword: _smtpPassword.text,
          smtpSsl: false,
          smtpStarttls: _smtpStarttls,
        ),
      );
      if (!mounted) return;
      _show('Mailbox connected and synced.');
      widget.onConnected?.call();
      if (!widget.replaceExisting) Navigator.of(context).pop();
    } catch (exception) {
      if (!mounted) return;
      _show(exception is ApiException ? exception.message : 'Could not connect mailbox.');
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _show(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Connect mailbox'),
        leading: widget.replaceExisting
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                tooltip: 'Back',
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      body: AmbientBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Add an IMAP mailbox',
                    style: theme.textTheme.displaySmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Millo connects to your mailbox with IMAP for reading and '
                    'SMTP for sending. Your mailbox password is encrypted on '
                    'the server and is never sent to the app.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: colors.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                  const SizedBox(height: 24),
                  _Section(
                    title: 'IMAP',
                    icon: PhRegular.hardDrives,
                    child: Column(
                      children: [
                        _Field(
                          controller: _imapHost,
                          label: 'Server',
                          hint: 'imap.example.com',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: _Field(
                                controller: _imapPort,
                                label: 'Port',
                                hint: '993',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _Toggle(
                                label: 'SSL',
                                value: _imapSsl,
                                onChanged: (value) =>
                                    setState(() => _imapSsl = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _Field(
                          controller: _imapUsername,
                          label: 'Username',
                          hint: 'you@company.com',
                        ),
                        const SizedBox(height: 12),
                        _Field(
                          controller: _imapPassword,
                          label: 'Password',
                          hint: 'Mailbox password or app password',
                          obscure: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  _Section(
                    title: 'SMTP',
                    icon: PhRegular.envelopeSimple,
                    child: Column(
                      children: [
                        _Field(
                          controller: _smtpHost,
                          label: 'Server',
                          hint: 'smtp.example.com',
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              flex: 2,
                              child: _Field(
                                controller: _smtpPort,
                                label: 'Port',
                                hint: '587',
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _Toggle(
                                label: 'STARTTLS',
                                value: _smtpStarttls,
                                onChanged: (value) =>
                                    setState(() => _smtpStarttls = value),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _Field(
                          controller: _smtpUsername,
                          label: 'Username',
                          hint: 'you@company.com',
                        ),
                        const SizedBox(height: 12),
                        _Field(
                          controller: _smtpPassword,
                          label: 'Password',
                          hint: 'Mailbox password or app password',
                          obscure: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                    ),
                    child: _submitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Test and connect'),
                  ),
                  const SizedBox(height: 12),
                  Center(
                    child: Text(
                      'Use an app password where your provider requires one. '
                      'Gmail and Outlook may need app-specific credentials.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.icon,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      blur: 20,
      cornerRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: theme.colorScheme.primary),
              const SizedBox(width: 8),
              Text(title, style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.controller,
    required this.label,
    required this.hint,
    this.obscure = false,
    this.keyboardType,
  });

  final TextEditingController controller;
  final String label;
  final String hint;
  final bool obscure;
  final TextInputType? keyboardType;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: theme.textTheme.labelMedium),
        const SizedBox(height: 6),
        TextField(
          controller: controller,
          obscureText: obscure,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Theme.of(context).colorScheme.surface.withValues(alpha: 0.55),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          ),
        ),
      ],
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 6),
        Switch(value: value, onChanged: onChanged),
      ],
    );
  }
}