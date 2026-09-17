import 'dart:async';
import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:web_socket_channel/web_socket_channel.dart';
import '../config.dart';

/// Lightweight SignalR (JSON protocol) WebSocket client for the RealtimeHub.
///
/// Events broadcast by the server are delivered to listeners by name, e.g.
///   - "MomentCreated"  (moments from followed users)
///   - "ReviewCreated"  (live review updates on a place)
///   - "UserOnline"/"UserOffline" (presence)
class RealtimeService {
  RealtimeService._internal();

  static final RealtimeService instance = RealtimeService._internal();

  final _storage = const FlutterSecureStorage();
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;
  final Map<String, List<dynamic Function(Map<String, dynamic>)>> _listeners = {};
  bool _connected = false;
  Timer? _reconnectTimer;

  void on(String event, dynamic Function(Map<String, dynamic> payload) handler) {
    _listeners.putIfAbsent(event, () => []).add(handler);
  }

  void off(String event, dynamic Function(Map<String, dynamic> payload) handler) {
    _listeners[event]?.remove(handler);
  }

  bool get isConnected => _connected;

  Future<void> connect() async {
    if (_connected) return;

    final token = await _storage.read(key: 'accessToken');
    if (token == null || token.isEmpty) return;

    final host = _hubHost();
    final uri = Uri.parse('$host/hubs/realtime?access_token=$token');
    _channel = WebSocketChannel.connect(uri);

    _subscription = _channel!.stream.listen(
      _onData,
      onError: (_) => _handleDisconnect(),
      onDone: _handleDisconnect,
      cancelOnError: true,
    );

    // Send the SignalR JSON protocol handshake.
    _channel!.sink.add('{"protocol":"json","version":1}\u001e');
  }

  String _hubHost() {
    final base = AppConfig.baseUrl; // e.g. https://localhost:7186/api
    final host = base.replaceFirst(RegExp(r'^https?://'), '')
        .replaceFirst(RegExp(r'/api$'), '');
    final wsScheme = base.startsWith('https') ? 'wss' : 'ws';
    return '$wsScheme://$host';
  }

  void _send(String target, List<dynamic> arguments) {
    _channel?.sink.add('{"type":1,"target":"$target","arguments":${jsonEncode(arguments)}}\u001e');
  }

  void _onData(dynamic raw) {
    if (raw is! String) return;
    // SignalR frames are separated by 0x1e. JoinUserFeedGroup messages are processed one per frame.
    for (final frame in raw.split('\u001e')) {
      if (frame.trim().isEmpty) continue;
      try {
        final message = jsonDecode(frame) as Map<String, dynamic>;
        final type = message['type'] as int? ?? 0;
        if (type == 6) {
          // Handshake response received; join the authenticated user's feed group.
          _connected = true;
          _joinUserFeed();
          _presenceJoin();
        } else if (type == 1) {
          // Invocation from the server.
          final calls = message['target'] as String?;
          final args = message['arguments'] as List<dynamic>? ?? [];
          if (calls != null && args.isNotEmpty) {
            final payload = args.first;
            if (payload is Map<String, dynamic>) {
              _dispatch(calls, payload);
            }
          }
        }
      } catch (_) {
        // Ignore malformed frames.
      }
    }
  }

  Future<void> _joinUserFeed() async {
    final profile = await _getMyUserId();
    if (profile != null) _send('JoinUserFeedGroup', [profile]);
  }

  Future<void> _presenceJoin() async {
    final profile = await _getMyUserId();
    if (profile != null) _send('PresenceJoin', [profile]);
  }

  Future<void> joinPlaceGroup(String placeId) async {
    await connect();
    if (_connected) _send('JoinPlaceGroup', [placeId]);
  }

  void leavePlaceGroup(String placeId) {
    if (_connected) _send('LeavePlaceGroup', [placeId]);
  }

  String? _cachedUserId;

  Future<String?> _getMyUserId() async {
    final token = await _storage.read(key: 'accessToken');
    if (token == null) return null;
    try {
      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/users/me/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        _cachedUserId = data['userId'].toString();
        return _cachedUserId;
      }
    } catch (_) {}
    return _cachedUserId;
  }

  void _dispatch(String event, Map<String, dynamic> payload) {
    final handlers = _listeners[event];
    if (handlers == null) return;
    for (final handler in List.of(handlers)) {
      handler(payload);
    }
  }

  void _handleDisconnect() {
    _connected = false;
    _subscription?.cancel();
    _channel?.sink.close();
    // Schedule a lightweight reconnect (backoff).
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 10), connect);
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _connected = false;
    _subscription?.cancel();
    _channel?.sink.close();
  }
}