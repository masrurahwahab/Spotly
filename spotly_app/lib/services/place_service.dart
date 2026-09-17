import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config.dart';

class PlaceService {
  final _client = http.Client();
  final _storage = const FlutterSecureStorage();

  Future<String> createPlace({
    required String name,
    required String category,
    required String description,
    required String address,
    List<String> tags = const [],
    double lat = 52.5200, // Default to Berlin for now
    double lng = 13.4050,
  }) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/places'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _storage.read(key: 'accessToken')}'
      },
      body: jsonEncode({
        'name': name,
        'category': category,
        'description': description,
        'address': address,
        'tags': tags,
        'lat': lat,
        'lng': lng,
      }),
    );

    if (response.statusCode == 201) {
      return jsonDecode(response.body)['id'];
    }
    throw Exception('Failed to create place');
  }

  Future<Map<String, dynamic>?> reverseGeocode(double lat, double lng) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/geocode/reverse')
        .replace(queryParameters: {'lat': '$lat', 'lng': '$lng'});
    final response = await _client.get(uri);
    if (response.statusCode == 200) return jsonDecode(response.body);
    return null;
  }

  Future<Map<String, dynamic>> getPlace(String id) async {
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/places/$id'),
      headers: {
        'Authorization': 'Bearer ${await _storage.read(key: 'accessToken')}'
      },
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    throw Exception('Failed to fetch place');
  }

  Future<void> markVisited(String id) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/places/$id/visit'),
      headers: {
        'Authorization': 'Bearer ${await _storage.read(key: 'accessToken')}'
      },
    );
    if (response.statusCode != 200) throw Exception('Failed to mark as visited');
  }

  Future<void> createReview(String placeId, {required int rating, String? comment, List<String>? mediaAssetIds}) async {
    final response = await _client.post(
      Uri.parse('${AppConfig.baseUrl}/places/$placeId/reviews'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${await _storage.read(key: 'accessToken')}'
      },
      body: jsonEncode({
        'rating': rating,
        'comment': comment,
        'mediaAssetIds': mediaAssetIds,
      }),
    );
    if (response.statusCode != 201) throw Exception('Failed to submit review');
  }
}
