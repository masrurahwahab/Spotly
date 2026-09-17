import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_cancellable_tile_provider/flutter_map_cancellable_tile_provider.dart';

/// CORS-friendly raster tiles shared by every map screen.
///
/// OpenStreetMap's tile server is blocked on some networks and does not send
/// CORS headers reliably for canvas-rendered tiles on web, which results in a
/// blank/white map. CARTO's free basemaps are served from a CDN with CORS
/// enabled, so they render everywhere without an API key.
TileLayer buildSpotlyTileLayer({double maxZoom = double.infinity, TileBuilder? tileBuilder}) {
  return TileLayer(
    urlTemplate: 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}{r}.png',
    subdomains: const ['a', 'b', 'c', 'd'],
    userAgentPackageName: 'com.example.spotly_app',
    maxZoom: maxZoom,
    retinaMode: true,
    tileProvider: CancellableNetworkTileProvider(),
    tileBuilder: tileBuilder,
  );
}