import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Simple email/password session for the Millo prototype.
///
/// The server is intentionally local to the app: [signIn] validates the shape
/// of the credentials, mints an HS256 JWT, and stores it on the device. The
/// token is the credential future API calls should send as
/// `Authorization: Bearer <token>`.
///
/// Production replacement: point [signIn] at your auth endpoint, store the
/// returned token, and keep the signing secret server-side. Do not ship a
/// signing secret inside a client app and treat it as authentication.
class AuthService {
  AuthService({String? secret})
    : _secret =
          secret ??
          const String.fromEnvironment(
            'JWT_SECRET',
            defaultValue: defaultSecret,
          );

  static const String tokenKey = 'auth_token';
  static const String defaultSecret = 'millo-dev-secret-change-me';

  final String _secret;

  /// Mints a one-hour JWT and stores it in [SharedPreferences].
  Future<void> signIn({required String email, required String password}) async {
    final normalized = email.trim().toLowerCase();
    if (!_looksLikeEmail(normalized)) {
      throw ArgumentError('Enter a valid email address.');
    }
    if (password.length < 6) {
      throw ArgumentError('Password must be at least 6 characters.');
    }

    final jwt = JWT({'sub': normalized, 'email': normalized});
    final token = jwt.sign(
      SecretKey(_secret),
      algorithm: JWTAlgorithm.HS256,
      expiresIn: const Duration(hours: 1),
    );

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(tokenKey, token);
  }

  Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(tokenKey);
  }

  /// True when a stored token exists and has not expired.
  Future<bool> hasSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(tokenKey);
    if (token == null) return false;
    try {
      JWT.verify(token, SecretKey(_secret));
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool _looksLikeEmail(String value) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value);
  }
}
