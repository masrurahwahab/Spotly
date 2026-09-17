import 'package:flutter/material.dart';
import '../theme.dart';

class SpotlyNetworkImage extends StatelessWidget {
  const SpotlyNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  Widget _buildFallback() {
    final image = Container(
      width: width,
      height: height,
      color: SpotlyTheme.surfaceVariant,
      alignment: Alignment.center,
      child: const Icon(Icons.image, color: Colors.white38, size: 32),
    );

    if (borderRadius == null) return image;
    return ClipRRect(borderRadius: borderRadius!, child: image);
  }

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _buildFallback();

    final image = Image.network(
      url,
      width: width,
      height: height,
      fit: fit,
      errorBuilder: (_, __, ___) => _buildFallback(),
    );

    if (borderRadius == null) return image;
    return ClipRRect(borderRadius: borderRadius!, child: image);
  }
}