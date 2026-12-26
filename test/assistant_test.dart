import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:millo_app/screens/assistant_screen.dart';
import 'package:millo_app/services/ai_service.dart';
import 'package:millo_app/state/app_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('assistant sends a prompt and shows the provider reply',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'aiApiKey': 'test-key',
      'aiBaseUrl': 'https://example.test/v1/chat/completions',
      'aiModel': 'test-model',
    });

    final settings = AppSettings();
    final service = AiService(
      client: MockClient((_) async => http.Response(
        jsonEncode({
          'choices': [
            {'message': {'content': 'Here is the summary.'}},
          ],
        }),
        200,
      )),
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AssistantScreen(settings: settings, aiService: service),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Summarize my inbox');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(IconButton));
    await tester.pumpAndSettle();

    expect(find.text('Here is the summary.'), findsOneWidget);
    expect(find.text('Millo is thinking'), findsNothing);

    service.dispose();
  });

  testWidgets('assistant asks for a key when none is saved',
      (WidgetTester tester) async {
    final settings = AppSettings();
    final service = AiService(
      client: MockClient((_) async => http.Response('{}', 200)),
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AssistantScreen(settings: settings, aiService: service),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Hello');
    await tester.pumpAndSettle();
    await tester.tap(find.byType(IconButton));
    await tester.pump();

    expect(
      find.text('Add an AI API key in Settings to use Millo.'),
      findsOneWidget,
    );

    service.dispose();
  });
}