import 'package:flutter/material.dart';

import 'package:millo_app/screens/welcome_screen.dart';
import 'package:millo_app/services/auth_service.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/state/thread_store.dart';
import 'package:millo_app/theme/warm_glass.dart';

void main() {
  runApp(const MilloApp());
}

class MilloApp extends StatefulWidget {
  const MilloApp({super.key});

  @override
  State<MilloApp> createState() => _MilloAppState();
}

class _MilloAppState extends State<MilloApp> {
  late final AppSettings _settings = AppSettings();
  late final ThreadStore _threads = ThreadStore();
  late final AuthService _auth = AuthService();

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
          home: WelcomeScreen(
            settings: _settings,
            threads: _threads,
            auth: _auth,
          ),
        );
      },
    );
  }
}
