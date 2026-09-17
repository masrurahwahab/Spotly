import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config.dart';

class AdminService {
  final _client = http.Client();
  final _storage = const FlutterSecureStorage();

  Future<String?> _getToken() async => await _storage.read(key: 'accessToken');

  Future<Map<String, dynamic>> getStats() async {
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/admin/stats'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    if (response.statusCode == 403) throw Exception('403 Forbidden: Admin access required');
    if (response.statusCode == 401) throw Exception('401 Unauthorized: Please log in again');
    throw Exception('Failed to fetch admin stats (${response.statusCode})');
  }

  Future<Map<String, dynamic>> getUsers({String? query, String? role, int limit = 50}) async {
    final params = <String, String>{'limit': '$limit'};
    if (query != null && query.isNotEmpty) params['query'] = query;
    if (role != null && role.isNotEmpty) params['role'] = role;

    final uri = Uri.parse('${AppConfig.baseUrl}/admin/users').replace(queryParameters: params);
    final response = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch admin users');
  }

  Future<void> updateUserRole(String userId, String role) async {
    final response = await _client.patch(
      Uri.parse('${AppConfig.baseUrl}/admin/users/$userId/role'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: jsonEncode({'role': role}),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to update user role');
    }
  }

  Future<void> banUser(String userId, {String? reason}) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/admin/users/$userId/ban'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: jsonEncode({'reason': reason}),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to ban user');
    }
  }

  Future<void> unbanUser(String userId) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/admin/users/$userId/unban'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to unban user');
    }
  }

  Future<Map<String, dynamic>> getPlaces({String? query, bool reportedOnly = false, int limit = 50}) async {
    final params = <String, String>{
      'limit': '$limit',
      'reportedOnly': reportedOnly ? 'true' : 'false',
    };
    if (query != null && query.isNotEmpty) params['query'] = query;

    final uri = Uri.parse('${AppConfig.baseUrl}/admin/places').replace(queryParameters: params);
    final response = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch admin places');
  }

  Future<void> deletePlace(String placeId) async {
    final response = await _client.delete(
      Uri.parse('${AppConfig.baseUrl}/admin/places/$placeId'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete place');
    }
  }

  Future<Map<String, dynamic>> getReviews({bool reportedOnly = false, int limit = 50}) async {
    final params = <String, String>{
      'limit': '$limit',
      'reportedOnly': reportedOnly ? 'true' : 'false',
    };
    final uri = Uri.parse('${AppConfig.baseUrl}/admin/reviews').replace(queryParameters: params);
    final response = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch admin reviews');
  }

  Future<void> deleteReview(String reviewId) async {
    final response = await _client.delete(
      Uri.parse('${AppConfig.baseUrl}/admin/reviews/$reviewId'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete review');
    }
  }

  Future<Map<String, dynamic>> getMoments({int limit = 50}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/admin/moments').replace(queryParameters: {'limit': '$limit'});
    final response = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch admin moments');
  }

  Future<void> deleteMoment(String momentId) async {
    final response = await _client.delete(
      Uri.parse('${AppConfig.baseUrl}/admin/moments/$momentId'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete moment');
    }
  }

  Future<List<dynamic>> getReports({String? status, int limit = 50}) async {
    final params = <String, String>{'limit': '$limit'};
    if (status != null && status.isNotEmpty) params['status'] = status;

    final uri = Uri.parse('${AppConfig.baseUrl}/admin/reports').replace(queryParameters: params);
    final response = await _client.get(
      uri,
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch reports');
  }

  Future<void> resolveReport(String reportId, {bool dismiss = false}) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/admin/reports/$reportId/resolve'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: jsonEncode({'dismiss': dismiss}),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to resolve report');
    }
  }

  Future<void> createReport({
    required String targetType,
    required String targetId,
    String? reason,
    String? notes,
  }) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/reports'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: jsonEncode({
        'targetType': targetType,
        'targetId': targetId,
        'reason': reason,
        'notes': notes,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to create report');
    }
  }
}