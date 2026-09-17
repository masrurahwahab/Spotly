import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../services/place_service.dart';
import '../widgets/photos_upload_widget.dart';
import '../widgets/spotly_tile_layer.dart';
import '../theme.dart';
import '../services/auth_service.dart';
import 'map_picker_screen.dart';

class CreatePlaceScreen extends StatefulWidget {
  const CreatePlaceScreen({super.key});

  @override
  State<CreatePlaceScreen> createState() => _CreatePlaceScreenState();
}

class _CreatePlaceScreenState extends State<CreatePlaceScreen> {
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _addressController = TextEditingController();
  
  String _category = 'cafe';
  final List<String> _categories = ['cafe', 'bar', 'restaurant', 'park', 'gallery', 'other'];
  
  final List<String> _vibeTags = ['Atmospheric', 'Neon', 'Quiet', 'Lush', 'Social', 'Minimalist', 'Underground'];
  final List<String> _selectedTags = [];
  
  List<String> _mediaAssetIds = [];
  LatLng? _location;
  bool _isLoading = false;

  bool get _isDirty => _nameController.text.isNotEmpty || 
                      _descriptionController.text.isNotEmpty || 
                      _addressController.text.isNotEmpty ||
                      _mediaAssetIds.isNotEmpty ||
                      _selectedTags.isNotEmpty ||
                      _location != null;

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final address = _addressController.text.trim();

    final missing = <String>[
      if (name.isEmpty) 'Name',
      if (address.isEmpty) 'Address',
      if (_location == null) 'a pinned Location',
    ];

    if (missing.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Please fill in: ${missing.join(', ')}')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final placeService = PlaceService();
      final placeId = await placeService.createPlace(
        name: name,
        category: _category,
        description: _descriptionController.text.trim(),
        address: address,
        tags: _selectedTags,
        lat: _location!.latitude,
        lng: _location!.longitude,
      );
      
      if (_mediaAssetIds.isNotEmpty) {
        final authService = AuthService();
        for (final assetId in _mediaAssetIds) {
          await authService.confirmMedia(
            mediaAssetId: assetId,
            placeId: placeId,
          );
        }
      }
      
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool> _onWillPop() async {
    if (!_isDirty) return true;
    
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard changes?'),
        content: const Text('You have unsaved changes. Are you sure you want to cancel?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep Editing')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Discard', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    return result ?? false;
  }

  /// Look up a human-readable address for the pinned location and prefill the
  /// SPOT ADDRESS field when it is still empty, so the pill never has to show
  /// raw coordinates.
  Future<void> _maybeFillAddress(LatLng location) async {
    if (_addressController.text.trim().isNotEmpty) return;
    try {
      final result = await PlaceService().reverseGeocode(location.latitude, location.longitude);
      if (result != null && mounted && _addressController.text.trim().isEmpty) {
        final address = result['formattedAddress']?.toString();
        if (address != null && address.isNotEmpty) {
          setState(() => _addressController.text = address);
        }
      }
    } catch (_) {
      // Optional; the pill falls back to coordinates.
    }
  }

  void _showCategoryPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: SpotlyTheme.backgroundNavy,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _categories.map((c) => ListTile(
            title: Text(c, style: const TextStyle(color: Colors.white)),
            onTap: () {
              setState(() => _category = c);
              Navigator.pop(context);
            },
          )).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        if (await _onWillPop()) {
          if (mounted) Navigator.pop(context);
        }
      },
      child: Scaffold(
        body: Container(
          decoration: SpotlyTheme.mainGradient,
          child: SafeArea(
            child: Column(
              children: [
                _buildAppBar(),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('SPOT VISUALS', style: SpotlyTheme.sectionLabel),
                        const SizedBox(height: 4),
                        Text(
                          'Add up to 8 photos to show off this spot',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.5), fontSize: 12),
                        ),
                        const SizedBox(height: 12),
                        PhotosUploadWidget(
                          onPhotosUploaded: (ids) {
                            setState(() => _mediaAssetIds = List.of(ids));
                          },
                        ),
                        
                        const SizedBox(height: 32),
                        _buildLabel('PLACE NAME'),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _nameController,
                          style: const TextStyle(color: Colors.white),
                          decoration: SpotlyTheme.inputDecoration(hint: 'E.g. Neon Dreams Gallery'),
                        ),
                        
                        const SizedBox(height: 24),
                        _buildLabel('CATEGORY'),
                        const SizedBox(height: 8),
                        GestureDetector(
                          onTap: _showCategoryPicker,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            decoration: BoxDecoration(
                              color: SpotlyTheme.inputFill,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: Colors.white.withOpacity(0.1)),
                            ),
                            child: Row(
                              children: [
                                Text(_category, style: const TextStyle(color: Colors.white)),
                                const Spacer(),
                                const Icon(Icons.keyboard_arrow_down, color: Colors.white54),
                              ],
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 24),
                        _buildLabel('DESCRIPTION'),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _descriptionController,
                          style: const TextStyle(color: Colors.white),
                          maxLines: 3,
                          decoration: SpotlyTheme.inputDecoration(
                            hint: 'Describe the atmosphere, what makes this spot unique...',
                          ),
                        ),
                        
                        const SizedBox(height: 32),
                        _buildLabel('VIBE TAGS'),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: _vibeTags.map((tag) => _buildVibeChip(tag)).toList(),
                        ),
                        
                        const SizedBox(height: 32),
                        _buildLocationSection(),
                        
                        const SizedBox(height: 40),
                        _buildActions(),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: () async {
              if (await _onWillPop()) {
                if (mounted) Navigator.pop(context);
              }
            },
          ),
          const SizedBox(width: 8),
          const Text(
            'Create Place',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: SpotlyTheme.brandLavender,
              letterSpacing: -0.5,
            ),
          ),
          const Spacer(),
          IconButton(icon: const Icon(Icons.notifications_none, color: Colors.white70), onPressed: () {}),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(text, style: SpotlyTheme.fieldLabel);
  }

  Widget _buildVibeChip(String tag) {
    final isSelected = _selectedTags.contains(tag);
    return GestureDetector(
      onTap: () {
        setState(() {
          if (isSelected) _selectedTags.remove(tag);
          else _selectedTags.add(tag);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? SpotlyTheme.accentTeal.withOpacity(0.1) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? SpotlyTheme.accentTeal : Colors.white24,
            width: 1.5,
          ),
        ),
        child: Text(
          tag,
          style: TextStyle(
            color: isSelected ? SpotlyTheme.accentTeal : Colors.white,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  Widget _buildLocationSection() {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('LOCATION', style: SpotlyTheme.sectionLabel),
            TextButton(
              onPressed: () async {
                final picked = await Navigator.push<LatLng>(
                  context,
                  MaterialPageRoute(
                    builder: (context) => MapPickerScreen(initialLocation: _location),
                  ),
                );
                if (picked != null) {
                  setState(() => _location = picked);
                  _maybeFillAddress(picked);
                }
              },
              child: const Text('Edit Pins', style: TextStyle(color: SpotlyTheme.accentTeal)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 150,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Stack(
            children: [
              if (_location != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LayoutBuilder(builder: (context, constraints) {
                    return _StaticMapPreview(
                      lat: _location!.latitude,
                      lng: _location!.longitude,
                      width: constraints.maxWidth,
                      height: constraints.maxHeight,
                    );
                  }),
                )
              else
                const Center(child: Icon(Icons.map_outlined, color: SpotlyTheme.brandLavender, size: 40)),
              const Center(
                child: Icon(Icons.location_on, color: SpotlyTheme.accentMagenta, size: 36),
              ),
              Positioned(
                bottom: 12,
                left: 12,
                right: 12,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.location_on, color: SpotlyTheme.accentTeal, size: 14),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            _addressController.text.trim().isNotEmpty
                                ? _addressController.text.trim()
                                : (_location != null
                                    ? '${_location!.latitude.toStringAsFixed(4)}, ${_location!.longitude.toStringAsFixed(4)}'
                                    : 'No location selected'),
                            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w500),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildLabel('SPOT ADDRESS'),
        const SizedBox(height: 8),
        TextField(
          controller: _addressController,
          style: const TextStyle(color: Colors.white),
          onChanged: (_) => setState(() {}),
          decoration: SpotlyTheme.inputDecoration(
            hint: 'E.g. 124 Main Street, Berlin',
          ),
        ),
      ],
    );
  }

  Widget _buildActions() {
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _submit,
            style: SpotlyTheme.primaryButton,
            child: _isLoading 
              ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: SpotlyTheme.textIndigo))
              : const Text('Save Spot', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: () async {
              if (await _onWillPop()) {
                if (mounted) Navigator.pop(context);
              }
            },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: const BorderSide(color: Colors.white24),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
            ),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
        ),
      ],
    );
  }
}

/// Non-interactive static map preview used inside the create-place screen.
class _StaticMapPreview extends StatelessWidget {
  final double lat;
  final double lng;
  final double width;
  final double height;

  const _StaticMapPreview({
    required this.lat,
    required this.lng,
    required this.width,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: FlutterMap(
        options: MapOptions(
          initialCenter: LatLng(lat, lng),
          initialZoom: 15,
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
        ),
        children: [
          buildSpotlyTileLayer(),
        ],
      ),
    );
  }
}
