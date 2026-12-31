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

  Future<List<double>> embed({
    required String endpoint,
    required String apiKey,
    required String model,
    required String input,
  }) async {
    final uri = Uri.parse(_embeddingEndpoint(endpoint));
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
            'input': input,
          }),
        )
        .timeout(const Duration(seconds: 45));

    if (response.statusCode != 200) {
      throw AiException('AI embedding request failed with status ${response.statusCode}.');
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw const AiException('AI embedding response was not valid JSON.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const AiException('AI embedding response had an unexpected shape.');
    }
    final data = decoded['data'];
    if (data is! List || data.isEmpty) {
      throw const AiException('AI embedding response had no data.');
    }
    final first = data.first;
    if (first is! Map<String, dynamic>) {
      throw const AiException('AI embedding response had an unexpected item.');
    }
    final vector = first['embedding'];
    if (vector is! List) {
      throw const AiException('AI embedding response had no vector.');
    }
    return vector
        .whereType<num>()
        .map((value) => value.toDouble())
        .toList();
  }

  String _embeddingEndpoint(String chatEndpoint) {
    final trimmed = chatEndpoint.replaceAll(RegExp(r'/chat/completions/?$'), '');
    return Uri.parse('$trimmed/embeddings').toString();
  }

  void dispose() => _client.close();
}