import 'package:flutter/material.dart';

import 'package:millo_app/screens/connect_mailbox_screen.dart';
import 'package:millo_app/screens/millo_shell.dart';
import 'package:millo_app/screens/welcome_screen.dart';
import 'package:millo_app/services/millo_api.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/state/auth_session.dart';
import 'package:millo_app/state/mail_store.dart';
import 'package:millo_app/theme/warm_glass.dart';

void main() {
  runApp(const MilloApp());
}

class MilloApp extends StatefulWidget {
  const MilloApp({super.key, this.api});

  final MilloApi? api;

  @override
  State<MilloApp> createState() => _MilloAppState();
}

class _MilloAppState extends State<MilloApp> {
  late final AppSettings _settings = AppSettings();
  late final MilloApi _api = widget.api ?? HttpMilloApi();
  late final AuthSession _auth = AuthSession(_api);
  late final MailStore _mailStore = MailStore(_api);
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _auth.restore().whenComplete(() {
      if (mounted) setState(() => _ready = true);
    });
  }

  void _signedIn(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => AppGate(settings: _settings, mailStore: _mailStore)),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _settings,
      builder: (context, _) {
        return MaterialApp(
          title: 'Millo',
          debugShowCheckedModeBanner: false,
          theme: WarmGlass.lightTheme(),
          darkTheme: WarmGlass.darkTheme(),
          themeMode: _settings.themeMode,
          home: !_ready
              ? const _LoadingScreen()
              : _auth.isAuthenticated
                  ? AppGate(settings: _settings, mailStore: _mailStore)
                  : WelcomeScreen(
                      settings: _settings,
                      api: _api,
                      onAuthenticated: (context) => _signedIn(context),
                    ),
        );
      },
    );
  }
}

class AppGate extends StatefulWidget {
  const AppGate({
    super.key,
    required this.settings,
    required this.mailStore,
  });

  final AppSettings settings;
  final MailStore mailStore;

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> {
  bool _booted = false;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await widget.mailStore.bootstrap();
    if (mounted) setState(() => _booted = true);
  }

  @override
  Widget build(BuildContext context) {
    if (!_booted) return const _LoadingScreen();

    return AnimatedBuilder(
      animation: widget.mailStore,
      builder: (context, _) {
        if (widget.mailStore.mailbox == null) {
          return ConnectMailboxScreen(
            store: widget.mailStore,
            onConnected: () => widget.mailStore.loadThreads(),
          );
        }
        return MilloShell(
          settings: widget.settings,
          threads: widget.mailStore,
        );
      },
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}