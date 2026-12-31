import 'package:flutter/foundation.dart';

import '../services/millo_api.dart';

class AuthSession extends ChangeNotifier {
  AuthSession(this.api);

  final MilloApi api;

  bool restoring = true;

  bool get isAuthenticated => api.currentUser != null;

  Future<void> restore() async {
    restoring = true;
    notifyListeners();
    try {
      await api.restoreSession();
    } finally {
      restoring = false;
      notifyListeners();
    }
  }

  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await api.signIn(email: email, password: password);
    notifyListeners();
  }

  Future<void> signUp({
    required String email,
    required String password,
  }) async {
    await api.signUp(email: email, password: password);
    notifyListeners();
  }

  Future<void> logout() async {
    await api.logout();
    notifyListeners();
  }
}