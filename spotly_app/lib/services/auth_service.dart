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

  Future<Map<String, dynamic>> presignMedia({required String mimeType, required int fileSizeBytes}) async {
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.baseUrl}/media/presign'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${await _storage.read(key: 'accessToken')}'
        },
        body: jsonEncode({
          'mimeType': mimeType,
          'fileSizeBytes': fileSizeBytes,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      throw AuthException('Failed to get upload URL');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Network error');
    }
  }

  /// Uploads an image directly through the API (multipart). This is the
  /// preferred path because it works on every platform (web / desktop / mobile)
  /// and avoids the cross-origin mixed-content problems of a presigned PUT.
  Future<Map<String, dynamic>> uploadMedia({
    required List<int> bytes,
    required String mimeType,
  }) async {
    try {
      final token = await _storage.read(key: 'accessToken');
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('${AppConfig.baseUrl}/media/upload'),
      )
        ..headers['Authorization'] = 'Bearer $token'
        ..files.add(http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename: 'upload.jpg',
          contentType: http.MediaType.parse(mimeType),
        ));

      final streamed = await request.send().timeout(const Duration(seconds: 30));
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 201) {
        return jsonDecode(response.body);
      }
      throw AuthException('Upload failed (${response.statusCode})');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Network error during upload');
    }
  }

  Future<String> confirmMedia({required String mediaAssetId, required String placeId}) async {
    try {
      final response = await _client.post(
        Uri.parse('${AppConfig.baseUrl}/media/$mediaAssetId/confirm'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${await _storage.read(key: 'accessToken')}'
        },
        body: jsonEncode({
          'placeId': placeId,
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        return jsonDecode(response.body)['publicUrl'];
      }
      throw AuthException('Failed to confirm upload');
    } catch (e) {
      if (e is AuthException) rethrow;
      throw AuthException('Network error');
    }
  }

  Future<void> _handleResponse(http.Response response) async {
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      await _storage.write(key: 'accessToken', value: data['accessToken']);
      await _storage.write(key: 'refreshToken', value: data['refreshToken']);
      final role = data['role'] as String? ?? 'user';
      await _storage.write(key: 'userRole', value: role);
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
    await _storage.delete(key: 'userRole');
  }

  Future<String> getUserRole() async {
    final role = await _storage.read(key: 'userRole');
    if (role != null && role.isNotEmpty) return role;

    // Fallback: decode the JWT to extract the role claim directly.
    // This handles cases where the token was issued before we started
    // persisting the role in secure storage.
    final token = await _storage.read(key: 'accessToken');
    if (token == null || token.isEmpty) return 'user';

    try {
      final parts = token.split('.');
      if (parts.length == 3) {
        final payload = utf8.decode(base64Url.decode(parts[1]));
        final data = jsonDecode(payload) as Map<String, dynamic>;
        final jwtRole = data['role'] as String?;
        if (jwtRole != null && jwtRole.isNotEmpty) {
          await _storage.write(key: 'userRole', value: jwtRole);
          return jwtRole;
        }
      }
    } catch (_) {}

    return 'user';
  }

  bool isAdminRole(String role) {
    return role == 'admin' || role == 'mod';
  }
}
