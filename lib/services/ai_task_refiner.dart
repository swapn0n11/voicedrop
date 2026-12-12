import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

import '../models/action_item.dart';

class AiRefinementException implements Exception {
  const AiRefinementException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Optional cloud LLM refiner (Gemini or OpenAI) for turning messy voice
/// transcripts into crisp, structured action items.
class AiTaskRefiner {
  AiTaskRefiner({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const Duration _timeout = Duration(seconds: 9);

  static const String _systemPrompt = '''
Convert the user's messy voice transcript into a concise JSON list of actionable tasks.
Return ONLY valid JSON matching:
{"tasks":[{"title":"string","dueLabel":"string|null","tag":"string|null","priority":"high|normal|low"}]}
Rules:
- Split distinct actions into separate items.
- Keep titles crisp, imperative, and free of filler words (under 10 words).
- dueLabel should be concise like "Today · 5 PM", "Tomorrow", or null.
- tag should be a single lowercase word like "work", "errand", "reach-out", "health", "home", "finance", or null.
- priority is "high" only for urgent/time-critical items, "low" for someday/optional, otherwise "normal".
''';

  Future<List<ActionItem>> refine({
    required String transcript,
    required AiProvider provider,
    required String apiKey,
    DateTime? now,
  }) async {
    final trimmed = transcript.trim();
    if (trimmed.isEmpty) return const [];
    if (apiKey.trim().isEmpty) {
      throw const AiRefinementException('Missing API key');
    }

    final jsonText = switch (provider) {
      AiProvider.gemini => await _callGemini(trimmed, apiKey.trim()),
      AiProvider.openai => await _callOpenAi(trimmed, apiKey.trim()),
    };

    return _decodeTasks(
      jsonText,
      rawTranscript: trimmed,
      timestamp: now ?? DateTime.now(),
    );
  }

  Future<String> _callGemini(String transcript, String apiKey) async {
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent',
    );
    final response = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': apiKey,
          },
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': _systemPrompt},
              ],
            },
            'contents': [
              {
                'parts': [
                  {'text': 'Transcript: "$transcript"'},
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.2,
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiRefinementException(
        'Gemini error (${response.statusCode})',
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = payload['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) {
      throw const AiRefinementException('Empty Gemini response');
    }
    final content = candidates.first['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List?;
    final text = parts?.first['text'] as String?;
    if (text == null || text.trim().isEmpty) {
      throw const AiRefinementException('Invalid Gemini payload');
    }
    return text;
  }

  Future<String> _callOpenAi(String transcript, String apiKey) async {
    final uri = Uri.parse('https://api.openai.com/v1/chat/completions');
    final response = await _client
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': 'gpt-4o-mini',
            'temperature': 0.2,
            'response_format': {'type': 'json_object'},
            'messages': [
              {'role': 'system', 'content': _systemPrompt},
              {'role': 'user', 'content': 'Transcript: "$transcript"'},
            ],
          }),
        )
        .timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw AiRefinementException(
        'OpenAI error (${response.statusCode})',
      );
    }

    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = payload['choices'] as List?;
    final message = choices?.first['message'] as Map<String, dynamic>?;
    final text = message?['content'] as String?;
    if (text == null || text.trim().isEmpty) {
      throw const AiRefinementException('Invalid OpenAI payload');
    }
    return text;
  }

  List<ActionItem> _decodeTasks(
    String rawJson, {
    required String rawTranscript,
    required DateTime timestamp,
  }) {
    final cleaned = rawJson
        .replaceAll(RegExp(r'^```json\s*', multiLine: true), '')
        .replaceAll(RegExp(r'^```\s*', multiLine: true), '')
        .trim();

    final decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const AiRefinementException('Expected JSON object');
    }
    final list = decoded['tasks'];
    if (list is! List) {
      throw const AiRefinementException('Missing tasks array');
    }

    final results = <ActionItem>[];
    for (var i = 0; i < list.length; i++) {
      final entry = list[i];
      if (entry is! Map<String, dynamic>) continue;
      final title = (entry['title'] as String? ?? '').trim();
      if (title.isEmpty) continue;

      final priorityStr = (entry['priority'] as String? ?? 'normal').toLowerCase();
      final priority = TaskPriority.values.firstWhere(
        (p) => p.name == priorityStr,
        orElse: () => TaskPriority.normal,
      );

      final dueRaw = (entry['dueLabel'] as String?)?.trim();
      final tagRaw = (entry['tag'] as String?)?.trim().replaceAll('#', '');

      results.add(
        ActionItem(
          id: '${timestamp.microsecondsSinceEpoch}_ai_$i',
          title: title,
          rawTranscript: rawTranscript,
          dueLabel: (dueRaw != null && dueRaw.isNotEmpty) ? dueRaw : null,
          tag: (tagRaw != null && tagRaw.isNotEmpty)
              ? tagRaw.toLowerCase()
              : null,
          priority: priority,
          createdAt: timestamp,
          parsedByAi: true,
        ),
      );
    }
    return results;
  }

  void dispose() => _client.close();
}
