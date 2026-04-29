import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/session_user.dart';

class AuthApiException implements Exception {
  AuthApiException(this.message, {this.statusCode, this.code});

  final String message;
  final int? statusCode;
  final String? code;

  @override
  String toString() => 'AuthApiException($statusCode, $code): $message';
}

/// HTTP client for `/api/auth/*` endpoints.
class AuthApiClient {
  AuthApiClient(this.baseUrl) : assert(baseUrl.isNotEmpty);

  final String baseUrl;

  Uri _uri(String path) {
    final root = baseUrl.endsWith('/') ? baseUrl.substring(0, baseUrl.length - 1) : baseUrl;
    return Uri.parse('$root$path');
  }

  Map<String, String> get _jsonHeaders => const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Future<({String token, SessionUser user})> register({
    required String email,
    required String password,
    String name = '',
  }) async {
    final res = await http.post(
      _uri('/api/auth/register'),
      headers: _jsonHeaders,
      body: jsonEncode({'email': email, 'password': password, 'name': name}),
    );
    return _parseAuthResponse(res);
  }

  Future<({String token, SessionUser user})> login({
    required String email,
    required String password,
  }) async {
    final res = await http.post(
      _uri('/api/auth/login'),
      headers: _jsonHeaders,
      body: jsonEncode({'email': email, 'password': password}),
    );
    return _parseAuthResponse(res);
  }

  Future<SessionUser> me(String accessToken) async {
    final res = await http.get(
      _uri('/api/auth/me'),
      headers: {
        ..._jsonHeaders,
        'Authorization': 'Bearer $accessToken',
      },
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final userJson = body['user'] as Map<String, dynamic>;
      return SessionUser.fromJson(userJson);
    }
    throw _parseError(res);
  }

  Future<({String message, String? devResetToken})> forgotPassword(String email) async {
    final res = await http.post(
      _uri('/api/auth/forgot-password'),
      headers: _jsonHeaders,
      body: jsonEncode({'email': email}),
    );
    if (res.statusCode == 200) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final msg = body['message'] as String? ?? 'Request processed.';
      final dev = body['devResetToken'] as String?;
      return (message: msg, devResetToken: dev);
    }
    throw _parseError(res);
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    final res = await http.post(
      _uri('/api/auth/reset-password'),
      headers: _jsonHeaders,
      body: jsonEncode({
        'email': email,
        'token': token,
        'newPassword': newPassword,
      }),
    );
    if (res.statusCode == 200) return;
    throw _parseError(res);
  }

  ({String token, SessionUser user}) _parseAuthResponse(http.Response res) {
    if (res.statusCode == 200 || res.statusCode == 201) {
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      final token = body['token'] as String?;
      final userJson = body['user'] as Map<String, dynamic>?;
      if (token == null || userJson == null) {
        throw AuthApiException('Invalid server response');
      }
      return (token: token, user: SessionUser.fromJson(userJson));
    }
    throw _parseError(res);
  }

  AuthApiException _parseError(http.Response res) {
    try {
      final body = jsonDecode(res.body);
      if (body is Map<String, dynamic>) {
        final err = body['error'] as String? ?? 'Request failed';
        final code = body['code'] as String?;
        return AuthApiException(err, statusCode: res.statusCode, code: code);
      }
    } catch (_) {
      /* fall through */
    }
    return AuthApiException(
      res.body.isNotEmpty ? res.body : 'Request failed',
      statusCode: res.statusCode,
    );
  }
}
