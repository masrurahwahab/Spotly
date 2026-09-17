import 'dart:io';
import 'package:flutter/foundation.dart';

class AppConfig {
  // The backend base URL. There is no single fixed default that works for
  // every setup, so the value is resolved in this order:
  //
  //  1. A --dart-define override, which is the way to point a *physical*
  //     device at your dev machine:
  //       flutter run --dart-define=API_BASE_URL=http://192.168.1.50:5236/api
  //  2. Android emulator -> http://10.0.2.2:5236/api (host aliased as 10.0.2.2)
  //  3. iOS simulator -> http://localhost:5236/api
  //  4. Android release/anything else -> the device's own loopback
  //
  // The backend must be reachable over HTTP on port 5236. The Android app
  // already allows cleartext traffic (AndroidManifest.xml) and the iOS app
  // allows local networking (Info.plist ATS exception), both set up in this
  // project.
  static const String _dartDefineBaseUrl = String.fromEnvironment('API_BASE_URL');

  static String get baseUrl {
    if (_dartDefineBaseUrl.isNotEmpty) return _dartDefineBaseUrl;

    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:5236/api';
    }

    return 'http://localhost:5236/api';
  }
}