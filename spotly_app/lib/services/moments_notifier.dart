import 'package:flutter/foundation.dart';

/// App-wide tick used to tell feed/profile screens to re-fetch moments
/// after a new moment is posted (realtime may not be connected on web).
final ValueNotifier<int> momentsRefreshTick = ValueNotifier(0);