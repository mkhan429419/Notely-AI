import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class GroqService {
  GroqService._();
  static final GroqService instance = GroqService._();

  static const _url = 'https://api.groq.com/openai/v1/chat/completions';
  static const _model = 'llama-3.1-8b-instant';
  static const _timeout = Duration(seconds: 30);

  String get _key => AppConfig.geminiApiKey;

  Future<String> _call(String system, String user, {int maxTokens = 512}) async {
    final res = await http
        .post(
          Uri.parse(_url),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $_key',
          },
          body: jsonEncode({
            'model': _model,
            'messages': [
              {'role': 'system', 'content': system},
              {'role': 'user', 'content': user},
            ],
            'max_tokens': maxTokens,
            'temperature': 0.3,
          }),
        )
        .timeout(_timeout);

    if (res.statusCode != 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final msg = (body['error'] as Map?)?.containsKey('message') == true
          ? body['error']['message'] as String
          : 'HTTP ${res.statusCode}';
      throw GroqException(msg);
    }

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    return (data['choices'] as List).first['message']['content'] as String;
  }

  String _clean(String raw) =>
      raw.replaceAll(RegExp(r'```[a-z]*\n?'), '').replaceAll('```', '').trim();

  // Returns {summary, suggestedTitle, tags} in one call.
  Future<NoteAnalysis> analyzeNote(String content) async {
    final raw = await _call(
      'You are a JSON API. Respond ONLY with valid JSON — no markdown, no explanation.',
      'Analyze this note and return JSON with exactly these keys:\n'
          '"summary" (2-3 sentence summary),\n'
          '"suggestedTitle" (short title),\n'
          '"tags" (array of 3-5 lowercase tag strings).\n\n'
          'Note:\n$content',
    );

    try {
      final map = jsonDecode(_clean(raw)) as Map<String, dynamic>;
      return NoteAnalysis(
        summary: map['summary'] as String? ?? '',
        suggestedTitle: map['suggestedTitle'] as String? ?? '',
        tags: (map['tags'] as List?)?.cast<String>() ?? [],
      );
    } catch (_) {
      // Graceful fallback: return whatever text came back as the summary.
      return NoteAnalysis(summary: _clean(raw), suggestedTitle: '', tags: []);
    }
  }

  // Translates title and description to the target language.
  Future<NoteTranslation> translateNote({
    required String title,
    required String description,
    required String targetLanguage,
  }) async {
    final raw = await _call(
      'You are a JSON API. Respond ONLY with valid JSON — no markdown, no explanation.',
      'Translate the following note to $targetLanguage.\n'
          'Return JSON with exactly these keys:\n'
          '"title" (translated title),\n'
          '"description" (translated description).\n\n'
          'Title: $title\n'
          'Description: $description',
      maxTokens: 1024,
    );

    try {
      final map = jsonDecode(_clean(raw)) as Map<String, dynamic>;
      return NoteTranslation(
        title: map['title'] as String? ?? title,
        description: map['description'] as String? ?? description,
      );
    } catch (_) {
      return NoteTranslation(title: title, description: description);
    }
  }

  // Returns a list of task text strings extracted from the note.
  Future<List<String>> extractTasks(String content) async {
    final raw = await _call(
      'You are a JSON API. Respond ONLY with a valid JSON array of strings — no markdown.',
      'Extract every actionable task from this note. Return only the JSON array.\n\n'
          'Note:\n$content',
      maxTokens: 1024,
    );

    try {
      final list = jsonDecode(_clean(raw)) as List;
      return list.cast<String>();
    } catch (_) {
      // Try to find array boundaries in the raw text.
      final start = raw.indexOf('[');
      final end = raw.lastIndexOf(']');
      if (start != -1 && end > start) {
        try {
          final list = jsonDecode(raw.substring(start, end + 1)) as List;
          return list.cast<String>();
        } catch (_) {}
      }
      return [];
    }
  }
}

class NoteAnalysis {
  final String summary;
  final String suggestedTitle;
  final List<String> tags;

  const NoteAnalysis({
    required this.summary,
    required this.suggestedTitle,
    required this.tags,
  });
}

class NoteTranslation {
  final String title;
  final String description;

  const NoteTranslation({required this.title, required this.description});
}

class GroqException implements Exception {
  final String message;
  const GroqException(this.message);
  @override
  String toString() => message;
}
