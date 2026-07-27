import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config.dart';

class AuthException implements Exception {
  final String message;
  final Map<String, dynamic>? errors;
  AuthException(this.message, {this.errors});
}

class AuthService {
  final _storage = const FlutterSecureStorage();
  final http.Client _client = http.Client();

  Future<void> register({required String email, required String password, required String displayName}) async {
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.baseUrl}/auth/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
          'displayName': displayName,
        }),
      ).timeout(const Duration(seconds: 10));

      await _handleResponse(response);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Network error. Please try again.');
    }
  }

  Future<void> login({required String email, required String password}) async {
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': email,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10));

      await _handleResponse(response);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Network error. Please try again.');
    }
  }

  Future<void> googleLogin({required String idToken}) async {
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.baseUrl}/auth/google'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
        }),
      ).timeout(const Duration(seconds: 10));

      await _handleResponse(response);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Network error. Please try again.');
    }
  }

  Future<void> appleLogin({required String idToken, String? displayName}) async {
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.baseUrl}/auth/apple'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'idToken': idToken,
          'displayName': displayName,
        }),
      ).timeout(const Duration(seconds: 10));

      await _handleResponse(response);
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Network error. Please try again.');
    }
  }

  Future<void> _handleResponse(http.Response response) async {
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      await _storage.write(key: 'accessToken', value: data['accessToken']);
      await _storage.write(key: 'refreshToken', value: data['refreshToken']);
      return;
    }

    if (response.statusCode == 429) {
      throw AuthException('Too many attempts, try again later');
    }

    if (response.statusCode == 401) {
      throw AuthException('Invalid credentials');
    }

    if (response.statusCode == 409) {
      // Conflict - usually email already exists
      throw AuthException('Email already exists', errors: {'email': 'Email already exists'});
    }

    // Try to parse validation errors
    try {
      final errorData = jsonDecode(response.body);
      if (errorData['errors'] != null) {
        throw AuthException('Validation failed', errors: errorData['errors']);
      }
      throw AuthException(errorData['error']?['message'] ?? 'An error occurred');
    } catch (_) {
      throw AuthException('An unexpected error occurred (Status ${response.statusCode})');
    }
  }

  Future<void> logout() async {
    await _storage.delete(key: 'accessToken');
    await _storage.delete(key: 'refreshToken');
  }
}
