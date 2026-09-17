import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../config.dart';
import '../models/home_models.dart';

class HomeService {
  final _client = http.Client();
  final _storage = const FlutterSecureStorage();

  Future<HomeFeed> getFeed() async {
    final token = await _storage.read(key: 'accessToken');
    final response = await _client.get(
      Uri.parse('${AppConfig.baseUrl}/home'),
      headers: token != null
          ? {'Authorization': 'Bearer $token'}
          : const <String, String>{},
    ).timeout(const Duration(seconds: 10));

    if (response.statusCode == 200) {
      return HomeFeed.fromJson(json.decode(response.body));
    }
    throw Exception('Failed to load home feed (${response.statusCode})');
  }
}