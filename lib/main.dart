import 'package:flutter/material.dart';

import 'package:millo_app/screens/welcome_screen.dart';
import 'package:millo_app/theme/warm_glass.dart';

void main() {
  runApp(const MilloApp());
}

class MilloApp extends StatelessWidget {
  const MilloApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Millo',
      debugShowCheckedModeBanner: false,
      theme: WarmGlass.lightTheme(),
      darkTheme: WarmGlass.darkTheme(),
      themeMode: ThemeMode.system,
      home: const WelcomeScreen(),
    );
  }
}