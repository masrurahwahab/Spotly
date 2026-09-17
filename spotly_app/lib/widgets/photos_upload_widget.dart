import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:dotted_border/dotted_border.dart';
import '../services/auth_service.dart';
import '../theme.dart';

class PhotosUploadWidget extends StatefulWidget {
  /// Called with the list of successfully uploaded media asset ids.
  final ValueChanged<List<String>> onPhotosUploaded;

  const PhotosUploadWidget({super.key, required this.onPhotosUploaded});

  @override
  State<PhotosUploadWidget> createState() => PhotosUploadWidgetState();
}

class PhotosUploadWidgetState extends State<PhotosUploadWidget> {
  static const int maxPhotos = 8;

  final ImagePicker _picker = ImagePicker();
  final List<_PendingPhoto> _pending = [];
  bool _isUploading = false;

  List<String> get uploadedAssetIds =>
      _pending.where((p) => p.assetId != null).map((p) => p.assetId!).toList();

  Future<void> _pickImages() async {
    if (_pending.length >= maxPhotos) {
      _showMessage('You can add up to $maxPhotos photos.');
      return;
    }

    final remaining = maxPhotos - _pending.length;
    final images = await _picker.pickMultiImage(limit: remaining, imageQuality: 85);

    for (final XFile? image in images) {
      if (image == null) continue;
      final bytes = await image.readAsBytes();
      final compressedBytes = await _compressImage(bytes);
      if (!mounted) return;
      setState(() {
        _pending.add(_PendingPhoto(bytes: compressedBytes));
      });
    }

    // Upload after the pending list is rendered, one at a time.
    await _uploadQueued();
  }

  Future<Uint8List> _compressImage(Uint8List bytes) async {
    return await FlutterImageCompress.compressWithList(
      bytes,
      quality: 85,
      minWidth: 1920,
      minHeight: 1920,
    );
  }

  Future<void> _uploadQueued() async {
    final pending = _pending.where((p) => p.assetId == null && !p.isUploading).toList();
    if (pending.isEmpty) return;

    setState(() {
      _isUploading = true;
      for (final p in pending) {
        p.isUploading = true;
      }
    });

    final authService = AuthService();
    var failure = false;

    for (final photo in pending) {
      try {
        final result = await authService.uploadMedia(
          bytes: photo.bytes,
          mimeType: 'image/jpeg',
        );
        if (!mounted) return;
        setState(() => photo.assetId = result['mediaAssetId']?.toString());
      } catch (e) {
        failure = true;
        if (!mounted) return;
        setState(() {
          photo.isUploading = false;
          _pending.remove(photo);
        });
      }
    }

    if (!mounted) return;
    setState(() => _isUploading = false);

    if (failure) {
      _showMessage('One or more photos failed to upload. Try again.');
    }

    notifyChanged();
  }

  void notifyChanged() {
    widget.onPhotosUploaded(uploadedAssetIds);
  }

  void _removePhoto(_PendingPhoto photo) {
    setState(() => _pending.remove(photo));
    notifyChanged();
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: SpotlyTheme.backgroundSlate,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gridCount = _pending.length + 1;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: Text(
            '${_pending.length}/$maxPhotos',
            style: const TextStyle(
              color: SpotlyTheme.accentTeal,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.5,
            ),
          ),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 0.85,
          ),
          itemCount: gridCount,
          itemBuilder: (context, index) {
            if (index < _pending.length) {
              return _buildPhotoTile(_pending[index]);
            }
            return _buildAddTile();
          },
        ),
      ],
    );
  }

  Widget _buildAddTile() {
    return GestureDetector(
      onTap: _isUploading ? null : _pickImages,
      child: DottedBorder(
        options: RoundedRectDottedBorderOptions(
          radius: const Radius.circular(16),
          dashPattern: const [6, 3],
          strokeWidth: 2,
          color: Colors.white.withValues(alpha: 0.25),
        ),
        child: _isUploading
            ? const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: SpotlyTheme.brandLavender,
                  ),
                ),
              )
            : Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.add_a_photo_outlined,
                        color: SpotlyTheme.brandLavender, size: 26),
                    const SizedBox(height: 8),
                    Text(
                      'Add Photo',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _buildPhotoTile(_PendingPhoto photo) {
    return Stack(
      fit: StackFit.expand,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.memory(photo.bytes, fit: BoxFit.cover),
        ),
        if (photo.isUploading || photo.assetId == null && photo.isUploading)
          Container(
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: SpotlyTheme.brandLavender,
              ),
            ),
          ),
        Positioned(
          top: 4,
          right: 4,
          child: GestureDetector(
            onTap: _isUploading ? null : () => _removePhoto(photo),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.black54,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white, size: 14),
            ),
          ),
        ),
      ],
    );
  }
}

class _PendingPhoto {
  final Uint8List bytes;
  String? assetId;
  bool isUploading;

  _PendingPhoto({required this.bytes, this.assetId, this.isUploading = false});
}
