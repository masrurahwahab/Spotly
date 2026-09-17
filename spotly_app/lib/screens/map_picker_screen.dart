import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../theme.dart';
import '../widgets/spotly_tile_layer.dart';

/// Full-screen map picker. The user drags the map; the pin stays centered on
/// the screen and the current center coordinates are returned on confirmation.
class MapPickerScreen extends StatefulWidget {
  final LatLng? initialLocation;

  const MapPickerScreen({super.key, this.initialLocation});

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final MapController _mapController = MapController();
  late LatLng _current;

  @override
  void initState() {
    super.initState();
    _current = widget.initialLocation ?? const LatLng(52.5200, 13.4050);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  void _confirm() {
    final center = _mapController.camera.center;
    Navigator.pop(context, LatLng(center.latitude, center.longitude));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SpotlyTheme.backgroundNavy,
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _current,
              initialZoom: 15,
              minZoom: 3,
              maxZoom: 18,
              interactionOptions: const InteractionOptions(flags: InteractiveFlag.all),
            ),
            children: [
              buildSpotlyTileLayer(),
            ],
          ),
          // Centered pin
          const Center(
            child: Icon(Icons.location_on, color: SpotlyTheme.accentMagenta, size: 48),
          ),
          // Top bar
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.close, color: Colors.white),
                    onPressed: () => Navigator.pop(context),
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Pin the Spot',
                    style: TextStyle(
                      color: SpotlyTheme.brandLavender,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Bottom confirm bar
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: Colors.black87,
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.my_location, color: SpotlyTheme.accentTeal, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        '${_current.latitude.toStringAsFixed(5)}, ${_current.longitude.toStringAsFixed(5)}',
                        style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _confirm,
                    style: SpotlyTheme.primaryButton,
                    child: const Text('Use This Location'),
                  ),
                ),
              ],
            ),
          ),
          // Floating recenter to initial
          Positioned(
            right: 16,
            bottom: 140,
            child: FloatingActionButton.small(
              heroTag: 'recenter',
              backgroundColor: SpotlyTheme.backgroundSlate,
              onPressed: () {
                _mapController.move(_current, 15);
              },
              child: const Icon(Icons.my_location, color: SpotlyTheme.brandLavender),
            ),
          ),
        ],
      ),
    );
  }
}
