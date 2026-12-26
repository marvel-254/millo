import 'package:flutter/material.dart';

import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/theme/phosphor.dart';
import 'package:millo_app/widgets/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.settings});

  final AppSettings settings;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _aiKey = TextEditingController();
  late final TextEditingController _host = TextEditingController();
  late final TextEditingController _port = TextEditingController();
  late final TextEditingController _user = TextEditingController();
  late final TextEditingController _password = TextEditingController();
  late final TextEditingController _baseUrl = TextEditingController();
  late final TextEditingController _model = TextEditingController();

  bool _showKey = false;
  bool _showPassword = false;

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
    _host.text = widget.settings.smtpHost;
    _port.text = '${widget.settings.smtpPort}';
    _user.text = widget.settings.smtpUser;
    _password.text = widget.settings.smtpPassword;
    _baseUrl.text = widget.settings.aiBaseUrl;
    _model.text = widget.settings.aiModel;
  }

  @override
  void dispose() {
    widget.settings.removeListener(_onSettingsLoaded);
    _aiKey.dispose();
    _host.dispose();
    _port.dispose();
    _user.dispose();
    _password.dispose();
    _baseUrl.dispose();
    _model.dispose();
    super.dispose();
  }

  void _save() {
    widget.settings.aiApiKey = _aiKey.text.trim();
    widget.settings.smtpHost = _host.text.trim();
    widget.settings.smtpPort = int.tryParse(_port.text) ?? 587;
    widget.settings.smtpUser = _user.text.trim();
    widget.settings.smtpPassword = _password.text;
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
                icon: PhRegular.hardDrives,
                title: 'SMTP',
                child: Column(
                  children: [
                    _TextField(
                      controller: _host,
                      hint: 'Server',
                    ),
                    const SizedBox(height: 10),
                    _TextField(
                      controller: _port,
                      hint: 'Port',
                      keyboardType: TextInputType.number,
                    ),
                    const SizedBox(height: 10),
                    _TextField(
                      controller: _user,
                      hint: 'Username',
                    ),
                    const SizedBox(height: 10),
                    _TextField(
                      controller: _password,
                      hint: 'Password',
                      obscure: _showPassword,
                      onToggleSecret: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ],
                ),
              ),
              _Section(
                icon: null,
                title: 'About',
                child: Text(
                  'Millo. Local-first. No account, no server.',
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

class _TextField extends StatelessWidget {
  const _TextField({
    required this.controller,
    required this.hint,
    this.obscure = false,
    this.keyboardType,
    this.onToggleSecret,
  });

  final TextEditingController controller;
  final String hint;
  final bool obscure;
  final TextInputType? keyboardType;
  final VoidCallback? onToggleSecret;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        hintText: hint,
        suffixIcon: onToggleSecret == null
            ? null
            : IconButton(
                tooltip: obscure ? 'Show password' : 'Hide password',
                icon: Icon(obscure ? PhRegular.eye : PhRegular.eyeSlash),
                onPressed: onToggleSecret,
              ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }
}