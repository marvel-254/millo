import 'dart:convert';

import 'package:http/http.dart' as http;

class AiException implements Exception {
  const AiException(this.message);

  final String message;

  @override
  String toString() => message;
}

class AiService {
  AiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  Future<String> complete({
    required String endpoint,
    required String apiKey,
    required String model,
    required List<Map<String, String>> messages,
  }) async {
    final uri = Uri.parse(endpoint);
    if (!uri.hasScheme) {
      throw const AiException('Enter a valid AI endpoint.');
    }

    final response = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': model,
            'messages': messages,
            'max_tokens': 600,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw AiException('AI request failed with status ${response.statusCode}.');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw const AiException('AI response was not valid JSON.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const AiException('AI response had an unexpected shape.');
    }

    final choices = decoded['choices'];
    if (choices is! List || choices.isEmpty) {
      throw const AiException('AI response had no choices.');
    }

    final first = choices.first;
    if (first is! Map<String, dynamic>) {
      throw const AiException('AI response had an unexpected choice.');
    }

    final message = first['message'];
    final content = message is Map<String, dynamic>
        ? message['content']
        : first['text'];

    if (content is! String || content.trim().isEmpty) {
      throw const AiException('AI returned an empty response.');
    }

    return content;
  }

  void dispose() => _client.close();
}