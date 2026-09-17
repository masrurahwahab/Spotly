import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import '../config.dart';
import '../theme.dart';
import '../widgets/shared_app_bar.dart';
import '../widgets/spotly_tile_layer.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> with TickerProviderStateMixin {
  final MapController _mapController = MapController();
  bool _hasMapMoved = false;
  bool _isLoading = false;
  bool _isLocating = false;
  bool _mapReady = false;

  // User location
  LatLng? _userLocation;
  StreamSubscription<Position>? _positionStream;
  String? _avatarUrl;

  // Places data
  List<dynamic> _places = [];
  String? _selectedPlaceId;
  String? _selectedPlaceName;

  // Default center (Lagos, Nigeria) — will be overridden by GPS
  static const LatLng _defaultCenter = LatLng(6.5244, 3.3792);
  static const double _defaultZoom = 14.0;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
    _initLocation();
  }

  Future<void> _loadAvatar() async {
    try {
      const storage = FlutterSecureStorage();
      final token = await storage.read(key: 'accessToken');
      if (token == null) return;
      final response = await http.get(
        Uri.parse('${AppConfig.baseUrl}/users/me/profile'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (response.statusCode == 200 && mounted) {
        final data = json.decode(response.body);
        setState(() => _avatarUrl = data['avatarUrl']?.toString());
      }
    } catch (_) {
      // Avatar is optional; ignore failures
    }
  }

  double _asDouble(dynamic value) {
    if (value is num) return value.toDouble();
    return 0.0;
  }

  @override
  void dispose() {
    _positionStream?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  /// Initialize GPS location services
  Future<void> _initLocation() async {
    setState(() => _isLocating = true);

    try {
      // Check if location services are enabled (on non-web platforms, or skip check on web as browser handles location prompts natively)
      if (!kIsWeb) {
        bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
        if (!serviceEnabled) {
          _showLocationSnackBar('Location services are disabled. Please enable GPS.');
          setState(() => _isLocating = false);
          return;
        }
      }

      // Check & request permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showLocationSnackBar('Location permission denied.');
          setState(() => _isLocating = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showLocationSnackBar('Location permission permanently denied. Please enable in Settings.');
        setState(() => _isLocating = false);
        return;
      }

      // Get current position
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      );

      final userLatLng = LatLng(position.latitude, position.longitude);

      setState(() {
        _userLocation = userLatLng;
        _isLocating = false;
      });

      // Animate to user location once map is ready
      if (_mapReady) {
        _animatedMapMove(userLatLng, 15.0);
      }

      // Listen for location updates
      _positionStream = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen((Position position) {
        if (mounted) {
          setState(() {
            _userLocation = LatLng(position.latitude, position.longitude);
          });
        }
      });
    } catch (e) {
      debugPrint('Location error: $e');
      _showLocationSnackBar('Could not get location.');
      setState(() => _isLocating = false);
    }
  }

  void _showLocationSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: SpotlyTheme.backgroundSlate,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          action: kIsWeb
              ? null
              : SnackBarAction(
                  label: 'SETTINGS',
                  textColor: SpotlyTheme.brandLavender,
                  onPressed: () => Geolocator.openLocationSettings(),
                ),
        ),
      );
    }
  }

  /// Smooth animated map movement
  void _animatedMapMove(LatLng destLocation, double destZoom) {
    final camera = _mapController.camera;
    final latTween = Tween<double>(begin: camera.center.latitude, end: destLocation.latitude);
    final lngTween = Tween<double>(begin: camera.center.longitude, end: destLocation.longitude);
    final zoomTween = Tween<double>(begin: camera.zoom, end: destZoom);

    final controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );

    final animation = CurvedAnimation(parent: controller, curve: Curves.easeInOut);

    controller.addListener(() {
      _mapController.move(
        LatLng(latTween.evaluate(animation), lngTween.evaluate(animation)),
        zoomTween.evaluate(animation),
      );
    });

    controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        controller.dispose();
      }
    });

    controller.forward();
  }

  void _onMapEvent(MapEvent event) {
    if (event is MapEventMove && event.source != MapEventSource.nonRotatedSizeChange) {
      if (!_hasMapMoved && event.source == MapEventSource.onDrag) {
        setState(() => _hasMapMoved = true);
      }
    }
  }

  Future<void> _fetchPlaces() async {
    setState(() {
      _isLoading = true;
      _hasMapMoved = false;
    });

    try {
      final bounds = _mapController.camera.visibleBounds;

      final queryParams = {
        'swLat': bounds.southWest.latitude.toString(),
        'swLng': bounds.southWest.longitude.toString(),
        'neLat': bounds.northEast.latitude.toString(),
        'neLng': bounds.northEast.longitude.toString(),
      };

      final uri = Uri.parse('${AppConfig.baseUrl}/places/map')
          .replace(queryParameters: queryParams);

      const storage = FlutterSecureStorage();
      final token = await storage.read(key: 'accessToken');
      final headers = token != null
          ? {'Authorization': 'Bearer $token'}
          : const <String, String>{};

      final response = await http.get(uri, headers: headers);

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          _places = data['places'] ?? [];
        });
      }
    } catch (e) {
      debugPrint('Error fetching places: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _zoomIn() {
    final currentZoom = _mapController.camera.zoom;
    _animatedMapMove(_mapController.camera.center, currentZoom + 1);
  }

  void _zoomOut() {
    final currentZoom = _mapController.camera.zoom;
    _animatedMapMove(_mapController.camera.center, currentZoom - 1);
  }

  void _recenter() {
    if (_userLocation != null) {
      _animatedMapMove(_userLocation!, 15.0);
    } else {
      _initLocation();
    }
  }

  @override
  Widget build(BuildContext context) {
    final center = _userLocation ?? _defaultCenter;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: const SharedAppBar(
        rightIcon: Icon(Icons.tune, color: Colors.white),
      ),
      body: Stack(
        children: [
          // ── Map ──
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: _defaultZoom,
              minZoom: 3,
              maxZoom: 18,
              onMapReady: () {
                _mapReady = true;
                if (_userLocation != null) {
                  _animatedMapMove(_userLocation!, 15.0);
                }
              },
              onMapEvent: _onMapEvent,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all,
              ),
              onTap: (_, __) {
                // Dismiss selected place pill
                if (_selectedPlaceId != null) {
                  setState(() {
                    _selectedPlaceId = null;
                    _selectedPlaceName = null;
                  });
                }
              },
            ),
            children: [
              // ── Tile Layer (CARTO basemap, CORS-friendly) ──
              buildSpotlyTileLayer(
                maxZoom: 19,
                tileBuilder: _darkModeTileBuilder,
              ),

              // ── User location marker (moving avatar) ──
              if (_userLocation != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: _userLocation!,
                      width: 52,
                      height: 52,
                      child: _UserLocationAvatar(avatarUrl: _avatarUrl),
                    ),
                  ],
                ),

              // ── Place markers (avatar/icon pins) ──
              if (_places.isNotEmpty)
                MarkerLayer(
                  markers: _places.map((place) {
                    final lat = _asDouble(place['lat']);
                    final lng = _asDouble(place['lng']);
                    final id = place['placeId']?.toString() ?? '';
                    final name = place['name']?.toString() ?? 'Place';
                    final thumb = place['thumbnailUrl']?.toString();
                    final isCreatedByMe = place['isCreatedByMe'] == true;
                    final isSelected = _selectedPlaceId == id;

                    return Marker(
                      point: LatLng(lat, lng),
                      width: isSelected ? 60 : 44,
                      height: isSelected ? 60 : 44,
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedPlaceId = id;
                            _selectedPlaceName = name;
                          });
                        },
                        child: _PlacePin(
                          thumbnailUrl: thumb,
                          isCreatedByMe: isCreatedByMe,
                          isSelected: isSelected,
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),

          // ── Loading overlay while getting GPS ──
          if (_isLocating)
            Positioned.fill(
              child: Container(
                color: SpotlyTheme.backgroundNavy.withOpacity(0.5),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 48,
                        height: 48,
                        child: CircularProgressIndicator(
                          color: SpotlyTheme.brandLavender,
                          strokeWidth: 3,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Finding your location...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // ── "Search this area" button ──
          if (_hasMapMoved)
            Positioned(
              top: 100,
              left: 0,
              right: 0,
              child: Center(
                child: _buildSearchThisAreaButton(),
              ),
            ),

          // ── Map controls (zoom + recenter) ──
          Positioned(
            right: 16,
            bottom: 200,
            child: _buildControlsCluster(),
          ),

          // ── Selected place pill ──
          if (_selectedPlaceName != null)
            Positioned(
              bottom: 120,
              left: 0,
              right: 0,
              child: Center(
                child: _buildSelectedPillLabel(_selectedPlaceName!),
              ),
            ),
        ],
      ),
    );
  }

  /// Apply a dark-mode tint to map tiles so they match the app's theme
  Widget _darkModeTileBuilder(BuildContext context, Widget tileWidget, TileImage tile) {
    return ColorFiltered(
      colorFilter: const ColorFilter.matrix(<double>[
        -0.2126, -0.7152, -0.0722, 0, 255, // Red
        -0.2126, -0.7152, -0.0722, 0, 255, // Green
        -0.2126, -0.7152, -0.0722, 0, 255, // Blue
         0,       0,       0,      1,   0, // Alpha
      ]),
      child: tileWidget,
    );
  }

  Widget _buildSearchThisAreaButton() {
    return GestureDetector(
      onTap: _isLoading ? null : _fetchPlaces,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: SpotlyTheme.backgroundNavy.withOpacity(0.9),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: SpotlyTheme.brandLavender.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: SpotlyTheme.brandLavender.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_isLoading)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: SpotlyTheme.brandLavender,
                ),
              )
            else
              const Icon(Icons.search, color: SpotlyTheme.brandLavender, size: 16),
            const SizedBox(width: 8),
            const Text(
              'SEARCH THIS AREA',
              style: TextStyle(
                color: SpotlyTheme.brandLavender,
                fontWeight: FontWeight.bold,
                fontSize: 12,
                letterSpacing: 1.2,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlsCluster() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildControlButton(Icons.add, _zoomIn),
        const SizedBox(height: 8),
        _buildControlButton(Icons.remove, _zoomOut),
        const SizedBox(height: 8),
        _buildControlButton(
          Icons.my_location,
          _recenter,
          isHighlighted: _userLocation != null,
        ),
      ],
    );
  }

  Widget _buildControlButton(IconData icon, VoidCallback onTap, {bool isHighlighted = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: SpotlyTheme.backgroundNavy.withOpacity(0.9),
          shape: BoxShape.circle,
          border: Border.all(
            color: isHighlighted
                ? SpotlyTheme.brandLavender.withOpacity(0.4)
                : Colors.white.withOpacity(0.1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Icon(
          icon,
          color: isHighlighted ? SpotlyTheme.brandLavender : Colors.white,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildSelectedPillLabel(String name) {
    return GestureDetector(
      onTap: () {
        // Navigate to Place Details
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              SpotlyTheme.backgroundNavy.withOpacity(0.95),
              SpotlyTheme.backgroundSlate.withOpacity(0.95),
            ],
          ),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: SpotlyTheme.brandLavender.withOpacity(0.3)),
          boxShadow: [
            BoxShadow(
              color: SpotlyTheme.brandLavender.withOpacity(0.15),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.place, color: SpotlyTheme.brandLavender, size: 18),
            const SizedBox(width: 8),
            Text(
              name.toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.arrow_forward_ios,
                color: Colors.white.withOpacity(0.5), size: 14),
          ],
        ),
      ),
    );
  }
}

/// Pulsing avatar widget for the user's GPS location. It renders the user's
/// profile picture (or a fallback icon) and moves as the GPS position updates.
class _UserLocationAvatar extends StatefulWidget {
  final String? avatarUrl;
  const _UserLocationAvatar({this.avatarUrl});

  @override
  State<_UserLocationAvatar> createState() => _UserLocationAvatarState();
}

class _UserLocationAvatarState extends State<_UserLocationAvatar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.3, end: 0.8).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Stack(
          alignment: Alignment.center,
          children: [
            // Outer pulsing ring
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SpotlyTheme.brandLavender.withOpacity(_animation.value * 0.35),
              ),
            ),
            // Avatar circle
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: SpotlyTheme.surfaceVariant,
                border: Border.all(color: Colors.white, width: 2.5),
                boxShadow: [
                  BoxShadow(
                    color: SpotlyTheme.brandLavender.withOpacity(0.5),
                    blurRadius: 8,
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: widget.avatarUrl != null && widget.avatarUrl!.isNotEmpty
                  ? Image.network(
                      widget.avatarUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          const Icon(Icons.person, color: Colors.white, size: 18),
                    )
                  : const Icon(Icons.person, color: Colors.white, size: 18),
            ),
          ],
        );
      },
    );
  }
}

/// A circular place pin that shows the spot's cover photo as an avatar when
/// available, or a category icon otherwise. Spots created by the user get a
/// highlighted ring so they stand out on the map.
class _PlacePin extends StatelessWidget {
  final String? thumbnailUrl;
  final bool isCreatedByMe;
  final bool isSelected;

  const _PlacePin({
    this.thumbnailUrl,
    required this.isCreatedByMe,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final hasThumb = thumbnailUrl != null && thumbnailUrl!.isNotEmpty;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: hasThumb ? Colors.transparent : SpotlyTheme.accentMagenta,
        border: Border.all(
          color: isCreatedByMe
              ? SpotlyTheme.accentTeal
              : (isSelected ? SpotlyTheme.brandLavender : Colors.white),
          width: isSelected ? 3 : 2,
        ),
        boxShadow: [
          BoxShadow(
            color: (isCreatedByMe
                    ? SpotlyTheme.accentTeal
                    : (isSelected ? SpotlyTheme.brandLavender : SpotlyTheme.accentMagenta))
                .withOpacity(isSelected ? 0.6 : 0.4),
            blurRadius: isSelected ? 12 : 6,
            spreadRadius: isSelected ? 2 : 0,
          ),
        ],
      ),
      child: ClipOval(
        child: hasThumb
            ? Image.network(
                thumbnailUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _categoryFallback(),
              )
            : _categoryFallback(),
      ),
    );
  }

  Widget _categoryFallback() {
    return const Icon(Icons.place, color: Colors.white, size: 22);
  }
}
