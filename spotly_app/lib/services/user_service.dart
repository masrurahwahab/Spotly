import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config.dart';

class UserService {
  final _client = http.Client();
  final _storage = const FlutterSecureStorage();

  Future<String?> _getToken() async => await _storage.read(key: 'accessToken');

  Future<Map<String, dynamic>> getMyProfile() async {
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/users/me/profile'),
      headers: {
        'Authorization': 'Bearer ${await _getToken()}'
      },
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch profile');
  }

  Future<List<dynamic>> getVisitedPlaces({String sortBy = 'recent'}) async {
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/users/me/visited?sortBy=$sortBy'),
      headers: {
        'Authorization': 'Bearer ${await _getToken()}'
      },
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch visited places');
  }

  Future<Map<String, dynamic>> getMomentsFeed({String? cursor, int limit = 20}) async {
    final url = Uri.parse('${AppConfig.baseUrl}/moments/feed?limit=$limit${cursor != null ? '&cursor=$cursor' : ''}');
    final response = await _client.get(
      url,
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch moments feed');
  }

  Future<Map<String, dynamic>> getMyMoments({String? cursor, int limit = 20}) async {
    final url = Uri.parse('${AppConfig.baseUrl}/moments/me?limit=$limit${cursor != null ? '&cursor=$cursor' : ''}');
    final response = await _client.get(
      url,
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch my moments');
  }

  Future<void> createMoment({
    required String placeId,
    required String mediaAssetId,
    String? caption,
  }) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/moments'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: jsonEncode({
        'placeId': placeId,
        'mediaAssetId': mediaAssetId,
        'caption': caption,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception('Failed to post moment');
    }
  }

  Future<List<dynamic>> getCollections() async {
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/collections'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body)['collections'];
    throw Exception('Failed to fetch collections');
  }

  Future<List<dynamic>> getNotifications() async {
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/notifications'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch notifications');
  }

  Future<int> getUnreadNotificationsCount() async {
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/notifications/unread-count'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200)
      return (jsonDecode(response.body)['count'] as num?)?.toInt() ?? 0;
    return 0;
  }

  Future<void> markNotificationRead(String id) async {
    await _client.post(
      Uri.parse('${AppConfig.baseUrl}/notifications/$id/read'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
  }

  Future<void> markAllNotificationsRead() async {
    await _client.post(
      Uri.parse('${AppConfig.baseUrl}/notifications/mark-all-read'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
  }

  Future<void> updateProfile({
    String? displayName,
    String? bio,
    bool? isProfilePublic,
    List<dynamic>? personalityTags,
  }) async {
    final body = <String, dynamic>{};
    if (displayName != null) body['displayName'] = displayName;
    if (bio != null) body['bio'] = bio;
    if (isProfilePublic != null) body['isProfilePublic'] = isProfilePublic;
    if (personalityTags != null) body['personalityTags'] = personalityTags;

    final response = await _client.put(
      Uri.parse('${AppConfig.baseUrl}/users/me/profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}'
      },
      body: jsonEncode(body),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to update profile');
    }
  }

  Future<void> changePassword({required String currentPassword, required String newPassword}) async {
    final response = await _client.put(
      Uri.parse('${AppConfig.baseUrl}/users/me/password'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}'
      },
      body: jsonEncode({
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to change password');
    }
  }

  Future<List<dynamic>> getMyReviews({String? cursor, int limit = 20}) async {
    final url = Uri.parse('${AppConfig.baseUrl}/users/me/reviews?limit=$limit${cursor != null ? '&cursor=$cursor' : ''}');
    final response = await _client.get(
      url,
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch user reviews');
  }

  Future<Map<String, dynamic>> getCollectionDetails(String id) async {
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/collections/$id'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch collection details');
  }

  Future<Map<String, dynamic>> createCollection(String name) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/collections'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _getToken()}',
      },
      body: jsonEncode({'name': name}),
    );
    if (response.statusCode == 200 || response.statusCode == 201) return jsonDecode(response.body);
    throw Exception('Failed to create collection');
  }

  Future<void> deleteCollection(String id) async {
    final response = await _client.delete(
      Uri.parse('${AppConfig.baseUrl}/collections/$id'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to delete collection');
    }
  }

  Future<void> removePlaceFromCollection(String collectionId, String placeId) async {
    final response = await _client.delete(
      Uri.parse('${AppConfig.baseUrl}/collections/$collectionId/places/$placeId'),
      headers: {'Authorization': 'Bearer ${await _getToken()}'},
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception('Failed to remove place from collection');
    }
  }
}

