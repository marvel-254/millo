import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:millo_app/screens/assistant_screen.dart';
import 'package:millo_app/services/ai_service.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:millo_app/state/mail_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_millo_api.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('assistant summarizes the inbox through the server',
      (WidgetTester tester) async {
    final settings = AppSettings();
    final store = MailStore(FakeMilloApi());

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AssistantScreen(
            settings: settings,
            aiService: AiService(
              client: MockClient((_) async => http.Response('{}', 200)),
            ),
            store: store,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Summarize inbox');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(IconButton).last);
    await tester.pumpAndSettle();

    expect(find.textContaining('Mock summary for thread'), findsWidgets);
  });

  testWidgets('assistant answers a chat message through the server',
      (WidgetTester tester) async {
    final settings = AppSettings();
    final store = MailStore(FakeMilloApi());

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AssistantScreen(
            settings: settings,
            aiService: AiService(
              client: MockClient((_) async => http.Response('{}', 200)),
            ),
            store: store,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(IconButton).last);
    await tester.pumpAndSettle();

    expect(find.text('Mock chat: Hello'), findsOneWidget);
  });
}