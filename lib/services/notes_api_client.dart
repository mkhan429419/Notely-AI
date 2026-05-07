import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/note.dart';

class NotesApiException implements Exception {
  NotesApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => 'NotesApiException($statusCode, $code): $message';
}

class NotesApiClient {
  NotesApiClient(this.baseUrl) : assert(baseUrl.isNotEmpty);

  final String baseUrl;

  Uri _uri(String path) {
    final root = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$root$path');
  }

  Map<String, String> get _jsonHeaders => const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Map<String, String> _authHeaders(String token) => {
        ..._jsonHeaders,
        'Authorization': 'Bearer $token',
      };

  Future<List<Note>> listNotes(String token) async {
    final res = await http.get(
      _uri('/api/notes'),
      headers: _authHeaders(token),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final list = body['notes'] as List<dynamic>? ?? [];
      return list
          .map((e) => Note.fromJson(Map<String, dynamic>.from(e as Map<dynamic, dynamic>)))
          .toList();
    }
    throw _parseError(res);
  }

  Future<Note> createNote(String token, Note draft) async {
    final res = await http.post(
      _uri('/api/notes'),
      headers: _authHeaders(token),
      body: jsonEncode(_writePayload(draft)),
    );
    if (res.statusCode == 201) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final noteJson = body['note'] as Map<String, dynamic>;
      return Note.fromJson(noteJson);
    }
    throw _parseError(res);
  }

  Future<Note> updateNote(String token, Note note) async {
    final res = await http.patch(
      _uri('/api/notes/${note.id}'),
      headers: _authHeaders(token),
      body: jsonEncode(_writePayload(note)),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final noteJson = body['note'] as Map<String, dynamic>;
      return Note.fromJson(noteJson);
    }
    throw _parseError(res);
  }

  Future<Note> extractTasks(String token, String noteId) async {
    final res = await http.post(
      _uri('/api/notes/$noteId/extract-tasks'),
      headers: _authHeaders(token),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final noteJson = body['note'] as Map<String, dynamic>;
      return Note.fromJson(noteJson);
    }
    throw _parseError(res);
  }

  Future<void> deleteNote(String token, String noteId) async {
    final res = await http.delete(
      _uri('/api/notes/$noteId'),
      headers: _authHeaders(token),
    );
    if (res.statusCode == 204) return;
    throw _parseError(res);
  }

  Map<String, dynamic> _writePayload(Note n) {
    return {
      'title': n.title,
      'description': n.description,
      'status': n.status,
      'iconCodePoint': n.iconCodePoint,
      'colorStartArgb': n.colorStartArgb,
      'colorEndArgb': n.colorEndArgb,
      if (n.dashboardHidden) 'dashboardHidden': true,
      if (n.items != null) 'items': n.items!,
      if (n.tasks != null) 'tasks': n.tasks!.map((t) => t.toJson()).toList(),
    };
  }

  NotesApiException _parseError(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        final err = body['error'] as String? ?? 'Request failed';
        final code = body['code'] as String?;
        return NotesApiException(err, statusCode: res.statusCode, code: code);
      }
    } catch (_) {
      /* fall through */
    }
    return NotesApiException(
      res.body.isNotEmpty ? res.body : 'Request failed',
      statusCode: res.statusCode,
    );
  }
}
