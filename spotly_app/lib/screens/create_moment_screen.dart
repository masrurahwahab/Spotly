import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../theme.dart';
import '../services/auth_service.dart';
import '../services/user_service.dart';

class CreateMomentScreen extends StatefulWidget {
  final String placeId;
  final String placeName;
  final String categoryArea;

  const CreateMomentScreen({
    super.key,
    required this.placeId,
    required this.placeName,
    required this.categoryArea,
  });

  @override
  State<CreateMomentScreen> createState() => _CreateMomentScreenState();
}

class _CreateMomentScreenState extends State<CreateMomentScreen> {
  final ImagePicker _picker = ImagePicker();
  final UserService _userService = UserService();
  final TextEditingController _captionController = TextEditingController();

  Uint8List? _photoBytes;
  String? _mediaAssetId;
  bool _isUploading = false;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1920,
      maxHeight: 1920,
      imageQuality: 85,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    final authService = AuthService();

    setState(() => _isUploading = true);
    try {
      final upload = await authService.uploadMedia(
        bytes: bytes,
        mimeType: 'image/jpeg',
      );
      if (!mounted) return;
      setState(() {
        _photoBytes = bytes;
        _mediaAssetId = upload['mediaAssetId']?.toString();
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Photo upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _submit() async {
    if (_mediaAssetId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attach a photo to post a moment')),
      );
      return;
    }

    setState(() => _isSubmitting = true);
    final caption = _captionController.text.trim();
    try {
      await _userService.createMoment(
        placeId: widget.placeId,
        mediaAssetId: _mediaAssetId!,
        caption: caption.isEmpty ? null : caption,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Moment posted!')),
        );
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error posting moment: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SpotlyTheme.backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Post Moment',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          children: [
            const SizedBox(height: 12),
            _buildHeader(),
            const SizedBox(height: 28),
            _buildPhotoSection(),
            const SizedBox(height: 24),
            _buildCaptionInput(),
            const SizedBox(height: 40),
            _buildSubmitButton(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            border: Border.all(color: SpotlyTheme.accentTeal),
            borderRadius: BorderRadius.circular(4),
          ),
          child: const Text(
            'SHARE YOUR VIBE',
            style: TextStyle(
              color: SpotlyTheme.accentTeal,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          widget.placeName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 30,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          widget.categoryArea,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white54, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildPhotoSection() {
    final photo = _photoBytes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Add a photo',
          style: TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: _isUploading ? null : _pickPhoto,
          child: photo == null
              ? Container(
                  height: 220,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.04),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white24),
                  ),
                  child: Center(
                    child: _isUploading
                        ? const CircularProgressIndicator(color: SpotlyTheme.brandLavender)
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: const [
                              Icon(Icons.camera_alt_outlined, color: Colors.white38, size: 40),
                              SizedBox(height: 8),
                              Text('Tap to add a photo', style: TextStyle(color: Colors.white54, fontSize: 13)),
                            ],
                          ),
                  ),
                )
              : Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(
                        photo,
                        height: 240,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: GestureDetector(
                        onTap: _isUploading
                            ? null
                            : () => setState(() {
                                  _photoBytes = null;
                                  _mediaAssetId = null;
                                }),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close, color: Colors.white, size: 16),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildCaptionInput() {
    return TextField(
      controller: _captionController,
      maxLines: 4,
      maxLength: 280,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        hintText: 'Write a caption...',
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: Colors.white.withValues(alpha: 0.04),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: SpotlyTheme.brandLavender),
        ),
      ),
    );
  }

  Widget _buildSubmitButton() {
    final bool isEnabled = !_isSubmitting;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: isEnabled ? _submit : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: SpotlyTheme.brandLavender,
          disabledBackgroundColor: SpotlyTheme.brandLavender.withValues(alpha: 0.3),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
        child: _isSubmitting
            ? const CircularProgressIndicator(color: Colors.white)
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Post Moment',
                    style: TextStyle(
                      color: Color(0xFF141428),
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.send_rounded, color: Color(0xFF141428), size: 18),
                ],
              ),
      ),
    );
  }
}