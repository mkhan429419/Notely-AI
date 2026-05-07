import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

class ApiService {
  ApiService._();
  static final ApiService instance = ApiService._();

  // Web (Chrome): use localhost. Android emulator: use 10.0.2.2.
  // Physical device: replace with your machine's LAN IP.
  static String get _base =>
      kIsWeb ? 'http://localhost:3000/api' : 'http://10.0.2.2:3000/api';

  String? _token;

  void setToken(String? token) => _token = token;

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        if (_token != null) 'Authorization': 'Bearer $_token',
      };

  // ── Auth ──────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> register({
    required String username,
    required String email,
    required String password,
  }) =>
      _post('/auth/register', {'username': username, 'email': email, 'password': password});

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) =>
      _post('/auth/login', {'email': email, 'password': password});

  // ── Notes ─────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getNotes() => _get('/notes');

  Future<Map<String, dynamic>> createNote(Map<String, dynamic> body) =>
      _post('/notes', body);

  Future<Map<String, dynamic>> updateNote(String id, Map<String, dynamic> body) =>
      _put('/notes/$id', body);

  Future<Map<String, dynamic>> deleteNote(String id) => _delete('/notes/$id');

  // ── Tasks ─────────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> getTasks() => _get('/tasks');

  Future<Map<String, dynamic>> batchSaveTasks({
    required String noteId,
    required List<Map<String, dynamic>> tasks,
  }) =>
      _post('/tasks/batch', {'noteId': noteId, 'tasks': tasks});

  Future<Map<String, dynamic>> updateTask(String id, Map<String, dynamic> body) =>
      _put('/tasks/$id', body);

  Future<Map<String, dynamic>> deleteTask(String id) => _delete('/tasks/$id');

  // ── HTTP helpers ──────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> _get(String path) async {
    final res = await http.get(Uri.parse('$_base$path'), headers: _headers);
    return _parse(res);
  }

  Future<Map<String, dynamic>> _post(String path, Map<String, dynamic> body) async {
    final res = await http.post(
      Uri.parse('$_base$path'),
      headers: _headers,
      body: jsonEncode(body),
    );
    return _parse(res);
  }

  Future<Map<String, dynamic>> _put(String path, Map<String, dynamic> body) async {
    final res = await http.put(
      Uri.parse('$_base$path'),
      headers: _headers,
      body: jsonEncode(body),
    );
    return _parse(res);
  }

  Future<Map<String, dynamic>> _delete(String path) async {
    final res = await http.delete(Uri.parse('$_base$path'), headers: _headers);
    return _parse(res);
  }

  Map<String, dynamic> _parse(http.Response res) {
    final body = jsonDecode(res.body) as Map<String, dynamic>;
    if (res.statusCode >= 200 && res.statusCode < 300) return body;
    throw ApiException(
      statusCode: res.statusCode,
      message: body['message'] as String? ?? 'Request failed',
    );
  }
}

class ApiException implements Exception {
  final int statusCode;
  final String message;
  const ApiException({required this.statusCode, required this.message});
  @override
  String toString() => 'ApiException($statusCode): $message';
}
