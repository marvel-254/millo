import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  AppSettings() {
    _load();
  }

  ThemeMode themeMode = ThemeMode.system;
  String aiApiKey = '';
  String aiBaseUrl = 'https://api.openai.com/v1/chat/completions';
  String aiModel = 'gpt-4o-mini';
  String aiEmbeddingModel = 'text-embedding-3-small';
  String aiMemory = '';
  String smtpHost = 'smtp.example.com';
  int smtpPort = 587;
  String smtpUser = '';
  String smtpPassword = '';
  bool loaded = false;

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode = _themeModeFromString(prefs.getString('themeMode'));
    aiApiKey = prefs.getString('aiApiKey') ?? '';
    aiBaseUrl = prefs.getString('aiBaseUrl') ?? 'https://api.openai.com/v1/chat/completions';
    aiModel = prefs.getString('aiModel') ?? 'gpt-4o-mini';
    aiEmbeddingModel = prefs.getString('aiEmbeddingModel') ?? 'text-embedding-3-small';
    aiMemory = prefs.getString('aiMemory') ?? '';
    smtpHost = prefs.getString('smtpHost') ?? 'smtp.example.com';
    smtpPort = prefs.getInt('smtpPort') ?? 587;
    smtpUser = prefs.getString('smtpUser') ?? '';
    smtpPassword = prefs.getString('smtpPassword') ?? '';
    loaded = true;
    notifyListeners();
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('themeMode', themeMode.name);
    await prefs.setString('aiApiKey', aiApiKey);
    await prefs.setString('aiBaseUrl', aiBaseUrl);
    await prefs.setString('aiModel', aiModel);
    await prefs.setString('aiEmbeddingModel', aiEmbeddingModel);
    await prefs.setString('aiMemory', aiMemory);
    await prefs.setString('smtpHost', smtpHost);
    await prefs.setInt('smtpPort', smtpPort);
    await prefs.setString('smtpUser', smtpUser);
    await prefs.setString('smtpPassword', smtpPassword);
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode = mode;
    await save();
  }

  static ThemeMode _themeModeFromString(String? value) {
    return ThemeMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => ThemeMode.system,
    );
  }
}