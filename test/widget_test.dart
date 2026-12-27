import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:millo_app/main.dart';
import 'package:millo_app/services/auth_service.dart';

void main() {
  // Keep tests offline and fast: use the fallback font instead of fetching.
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> openInbox(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
  }

  Future<void> goToSignIn(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
  }

  testWidgets('Welcome screen renders the value prop and call to action', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    expect(find.text('Your inbox, without the noise'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Sam Rivera'), findsOneWidget);
  });

  testWidgets('Next opens the AI brief and Get started opens sign in', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Meet Millo, right in your inbox'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('email sign in opens the inbox', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    await goToSignIn(tester);

    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('email_field')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('email_field')),
      'maya@millo.app',
    );
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('password_field')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('password_field')),
      'password',
    );
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.text('Sam Rivera'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(AuthService.tokenKey);
    expect(token, isNotNull);
    final payload = JWT
        .verify(token!, SecretKey(AuthService.defaultSecret))
        .payload;
    expect(payload['email'], 'maya@millo.app');
  });

  testWidgets('sign in offers passkey instead of Google', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    await goToSignIn(tester);

    expect(find.text('Passkey'), findsOneWidget);
    expect(find.text('Google'), findsNothing);
  });

  testWidgets('password visibility can be toggled', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    await goToSignIn(tester);
    await tester.ensureVisible(
      find.byKey(const ValueKey<String>('password_field')),
    );
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey<String>('password_field')),
      'secret',
    );
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();

    final field = tester.widget<TextField>(
      find.byKey(const ValueKey<String>('password_field')),
    );
    expect(field.obscureText, isFalse);
  });

  testWidgets('Welcome screen fits a small phone without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    expect(find.text('Your inbox, without the noise'), findsOneWidget);
    expect(find.byType(CustomScrollView), findsOneWidget);
  });

  testWidgets('Next opens the inbox with threads', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    await openInbox(tester);

    expect(find.text('2 unread'), findsOneWidget);
    expect(find.text('Sam Rivera'), findsOneWidget);
    expect(find.text('Hannah Brooks'), findsOneWidget);
  });

  testWidgets(
    'replying to a thread appends the message and returns to the inbox',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const MilloApp());
      await tester.pumpAndSettle();

      await openInbox(tester);

      await tester.tap(find.text('Sam Rivera'));
      await tester.pumpAndSettle();

      expect(find.text('Reply to Sam Rivera'), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextField, 'Reply to Sam Rivera'),
        'I will confirm the parking space today.',
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send'));
      await tester.pump();

      expect(
        find.text('I will confirm the parking space today.'),
        findsOneWidget,
      );
      expect(find.text('Reply sent'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(
        find.text('I will confirm the parking space today.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('saving a draft shows it in Drafts', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    await openInbox(tester);

    await tester.tap(find.text('Sam Rivera'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextField, 'Reply to Sam Rivera'),
      'I will confirm the parking space today.',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Save draft'));
    await tester.pump();

    expect(find.text('Draft saved'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('nav-2')));
    await tester.pumpAndSettle();

    expect(find.text('Sam Rivera'), findsOneWidget);
    expect(find.text('Lease renewal: Suite 4B'), findsOneWidget);
  });

  testWidgets('settings theme switches to dark', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MilloApp());
    await tester.pumpAndSettle();

    await openInbox(tester);

    await tester.tap(find.byKey(const ValueKey('nav-3')));
    await tester.pumpAndSettle();

    expect(find.text('AI provider'), findsOneWidget);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
  });
}
