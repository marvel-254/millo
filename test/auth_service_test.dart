import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:millo_app/services/auth_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('signIn mints a verifiable JWT and stores it', () async {
    final auth = AuthService();
    await auth.signIn(email: 'Maya@Millo.App', password: 'password123');

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AuthService.tokenKey);
    expect(token, isNotNull);

    final jwt = JWT.verify(token!, SecretKey(AuthService.defaultSecret));
    final payload = jwt.payload;
    expect(payload['sub'], 'maya@millo.app');
    expect(payload['email'], 'maya@millo.app');
    expect(payload['exp'], isNotNull);
  });

  test('signIn rejects malformed email and short passwords', () async {
    final auth = AuthService();

    await expectLater(
      auth.signIn(email: 'not-an-email', password: 'password123'),
      throwsArgumentError,
    );
    await expectLater(
      auth.signIn(email: 'maya@millo.app', password: 'short'),
      throwsArgumentError,
    );
  });

  test('hasSession is false without a token and true after signIn', () async {
    final auth = AuthService();
    expect(await auth.hasSession(), isFalse);

    await auth.signIn(email: 'maya@millo.app', password: 'password123');
    expect(await auth.hasSession(), isTrue);
  });

  test('logout removes the stored token', () async {
    final auth = AuthService();
    await auth.signIn(email: 'maya@millo.app', password: 'password123');

    await auth.logout();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(AuthService.tokenKey), isNull);
    expect(await auth.hasSession(), isFalse);
  });
}
