import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/translate_language.dart';

class TranslateApiException implements Exception {
  TranslateApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => 'TranslateApiException($statusCode, $code): $message';
}

class TranslateApiClient {
  TranslateApiClient(this.baseUrl) : assert(baseUrl.isNotEmpty);

  final String baseUrl;

  Uri _uri(String path, [Map<String, String>? query]) {
    final root = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    final uri = Uri.parse('$root$path');
    if (query == null || query.isEmpty) return uri;
    return uri.replace(queryParameters: query);
  }

  Map<String, String> _headers(String token) => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        'Authorization': 'Bearer $token',
      };

  Future<List<TranslateLanguage>> listLanguages(
    String token, {
    String displayLanguage = 'en',
  }) async {
    final uri = _uri('/api/translate/languages', {'displayLanguage': displayLanguage});
    final res = await http.get(uri, headers: _headers(token));
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final list = body['languages'] as List<dynamic>? ?? [];
      return list
          .map((e) => TranslateLanguage.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    }
    throw _parseError(res);
  }

  Future<({String title, String description, List<String> items, String? detectedSource})> translate(
    String token, {
    required String target,
    String? source,
    required String title,
    required String description,
    List<String>? items,
  }) async {
    final payload = <String, dynamic>{
      'target': target,
      'title': title,
      'description': description,
      if (items != null && items.isNotEmpty) 'items': items,
    };
    if (source != null && source.trim().isNotEmpty) {
      payload['source'] = source.trim();
    }

    final res = await http.post(
      _uri('/api/translate'),
      headers: _headers(token),
      body: jsonEncode(payload),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final t = body['title'] as String? ?? '';
      final d = body['description'] as String? ?? '';
      final det = body['detectedSourceLanguage'] as String?;
      final rawItems = body['items'];
      List<String> outItems = [];
      if (rawItems is List) {
        outItems = rawItems.map((e) => e.toString()).toList();
      }
      return (title: t, description: d, items: outItems, detectedSource: det);
    }
    throw _parseError(res);
  }

  TranslateApiException _parseError(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        final err = body['error'] as String? ?? 'Request failed';
        final code = body['code'] as String?;
        return TranslateApiException(err, statusCode: res.statusCode, code: code);
      }
    } catch (_) {
      /* fall through */
    }
    return TranslateApiException(
      res.body.isNotEmpty ? res.body : 'Request failed',
      statusCode: res.statusCode,
    );
  }
}
