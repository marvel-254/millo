import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:millo_app/services/ai_service.dart';

void main() {
  test('AiService returns the model message', () async {
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(request.url.toString(), 'https://example.test/v1/chat/completions');
      expect(request.headers['Authorization'], 'Bearer test-key');
      return http.Response(
        jsonEncode({
          'choices': [
            {'message': {'content': 'Hello from the model'}},
          ],
        }),
        200,
      );
    });

    final service = AiService(client: client);
    final reply = await service.complete(
      endpoint: 'https://example.test/v1/chat/completions',
      apiKey: 'test-key',
      model: 'test-model',
      messages: [
        {'role': 'user', 'content': 'Hi'},
      ],
    );

    expect(reply, 'Hello from the model');
    service.dispose();
  });

  test('AiService throws on an error status', () async {
    final service = AiService(
      client: MockClient((_) async => http.Response('{}', 500)),
    );

    await expectLater(
      service.complete(
        endpoint: 'https://example.test/v1/chat/completions',
        apiKey: 'test-key',
        model: 'test-model',
        messages: [
          {'role': 'user', 'content': 'Hi'},
        ],
      ),
      throwsA(isA<AiException>()),
    );

    service.dispose();
  });

  test('AiService rejects an invalid endpoint', () async {
    final service = AiService();

    await expectLater(
      service.complete(
        endpoint: 'not a url',
        apiKey: 'test-key',
        model: 'test-model',
        messages: [
          {'role': 'user', 'content': 'Hi'},
        ],
      ),
      throwsA(isA<AiException>()),
    );

    service.dispose();
  });
}