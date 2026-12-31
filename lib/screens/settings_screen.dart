import 'package:flutter/material.dart';

import 'package:millo_app/screens/connect_mailbox_screen.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/state/mail_store.dart';
import 'package:millo_app/theme/phosphor.dart';
import 'package:millo_app/widgets/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.settings,
    required this.mailStore,
  });

  final AppSettings settings;
  final MailStore mailStore;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _aiKey = TextEditingController();
  late final TextEditingController _baseUrl = TextEditingController();
  late final TextEditingController _model = TextEditingController();

  bool _showKey = false;

  @override
  void initState() {
    super.initState();
    if (widget.settings.loaded) {
      _initializeControllers();
    } else {
      widget.settings.addListener(_onSettingsLoaded);
    }
  }

  void _onSettingsLoaded() {
    if (!widget.settings.loaded) return;
    widget.settings.removeListener(_onSettingsLoaded);
    _initializeControllers();
  }

  void _initializeControllers() {
    _aiKey.text = widget.settings.aiApiKey;
    _baseUrl.text = widget.settings.aiBaseUrl;
    _model.text = widget.settings.aiModel;
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsLoaded);
    _aiKey.dispose();
    _baseUrl.dispose();
    _model.dispose();
    super.dispose();
  }

  void _save() {
    widget.settings.aiApiKey = _aiKey.text.trim();
    widget.settings.aiBaseUrl = _baseUrl.text.trim();
    widget.settings.aiModel = _model.text.trim();
    widget.settings.save();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Settings saved')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.settings,
      builder: (context, _) {
        if (!widget.settings.loaded) {
          return const SafeArea(
            bottom: false,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        final theme = Theme.of(context);
        final colors = theme.colorScheme;

        return SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 18, 24, 32),
            children: [
              Text('Settings', style: theme.textTheme.displayLarge),
              const SizedBox(height: 20),
              _MailboxSection(store: widget.mailStore),
              const SizedBox(height: 16),
              _Section(
                icon: PhRegular.palette,
                title: 'Appearance',
                child: SegmentedButton<ThemeMode>(
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.light,
                      icon: Icon(PhRegular.sun, size: 18),
                      label: Text('Light'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      icon: Icon(PhRegular.moon, size: 18),
                      label: Text('Dark'),
                    ),
                    ButtonSegment(
                      value: ThemeMode.system,
                      icon: Icon(PhRegular.circleHalf, size: 18),
                      label: Text('System'),
                    ),
                  ],
                  selected: {widget.settings.themeMode},
                  onSelectionChanged: (selection) {
                    widget.settings.setTheme(selection.first);
                  },
                ),
              ),
              _Section(
                icon: PhRegular.key,
                title: 'AI provider',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _aiKey,
                      onChanged: (_) => setState(() {}),
                      obscureText: !_showKey,
                      decoration: InputDecoration(
                        hintText: 'API key',
                        suffixIcon: IconButton(
                          tooltip: _showKey ? 'Hide key' : 'Show key',
                          icon: Icon(_showKey ? PhRegular.eyeSlash : PhRegular.eye),
                          onPressed: () => setState(() => _showKey = !_showKey),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _baseUrl,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Endpoint',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _model,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Model',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Stored on this device and sent only to your endpoint.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _Section(
                icon: null,
                title: 'About',
                child: Text(
                  'Millo. Accounts and mailbox sync with Millo server.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: _save,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                ),
                child: const Text('Save settings'),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData? icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        blur: 18,
        cornerRadius: 24,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 18, color: colors.primary),
                  const SizedBox(width: 8),
                ],
                Text(title, style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 14),
            child,
          ],
        ),
      ),
    );
  }
}

class _MailboxSection extends StatelessWidget {
  const _MailboxSection({required this.store});

  final MailStore store;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final mailbox = store.mailbox;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GlassCard(
        blur: 18,
        cornerRadius: 24,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(PhRegular.hardDrives, size: 18, color: colors.primary),
                const SizedBox(width: 8),
                Text('Mailbox', style: theme.textTheme.titleMedium),
              ],
            ),
            const SizedBox(height: 14),
            if (store.loading && mailbox == null)
              const Row(
                children: [
                  SizedBox(
                    height: 18,
                    width: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Text('Connecting mailbox...')),
                ],
              )
            else if (mailbox == null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'No mailbox connected',
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Connect an IMAP mailbox to read and send mail.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ConnectMailboxScreen(store: store),
                        ),
                      );
                    },
                    icon: const Icon(PhRegular.hardDrives, size: 18),
                    label: const Text('Connect mailbox'),
                  ),
                ],
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    mailbox.imapUsername,
                    style: theme.textTheme.titleSmall,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${mailbox.imapHost}:${mailbox.imapPort} · ${mailbox.folder}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _formatSync(mailbox.lastSyncedAt),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: store.loading ? null : store.syncNow,
                    icon: const Icon(PhRegular.hardDrives, size: 18),
                    label: Text(store.loading ? 'Syncing...' : 'Sync now'),
                  ),
                ],
              ),
            if (store.error != null) ...[
              const SizedBox(height: 12),
              Text(
                store.error!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  String _formatSync(DateTime? value) {
    if (value == null) return 'Not synced yet';
    final local = value.toLocal();
    final now = DateTime.now();
    final minutes = now.difference(local).inMinutes;
    if (minutes < 1) return 'Just synced';
    if (minutes < 60) return 'Last synced $minutes min ago';
    if (minutes < 1440) return 'Last synced ${(minutes / 60).floor()} hr ago';
    return 'Last synced ${local.toString().substring(0, 16)}';
  }
}