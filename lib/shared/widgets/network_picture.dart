import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Network image that works for cross-origin hosts on Flutter Web (falls back
/// to an <img> element). Tries [url], then [fallbackUrl], then shows
/// [placeholder] (or a "Image unavailable" box).
class NetworkPicture extends StatefulWidget {
  const NetworkPicture({
    super.key,
    required this.url,
    this.fallbackUrl,
    this.placeholder,
    this.fit = BoxFit.cover,
    this.height,
    this.width,
    this.radius = 12,
  });

  final String url;
  final String? fallbackUrl;
  final Widget? placeholder;
  final BoxFit fit;
  final double? height;
  final double? width;
  final double radius;

  @override
  State<NetworkPicture> createState() => _NetworkPictureState();
}

class _NetworkPictureState extends State<NetworkPicture> {
  late String? _current = widget.url;

  void _failed() {
    final next = _current == widget.url &&
            widget.fallbackUrl != null &&
            widget.fallbackUrl!.isNotEmpty &&
            widget.fallbackUrl != widget.url
        ? widget.fallbackUrl
        : null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _current = next);
    });
  }

  @override
  Widget build(BuildContext context) {
    final url = _current;
    if (url == null) return widget.placeholder ?? _box(const _Unavailable());
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.radius),
      child: Image.network(
        url,
        key: ValueKey(url),
        fit: widget.fit,
        height: widget.height,
        width: widget.width,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return _box(const Center(child: CircularProgressIndicator(strokeWidth: 2)));
        },
        errorBuilder: (context, _, _) {
          _failed();
          return _box(const SizedBox.shrink());
        },
      ),
    );
  }

  Widget _box(Widget child) => Container(
        height: widget.height,
        width: widget.width,
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(widget.radius),
        ),
        child: child,
      );
}

class _Unavailable extends StatelessWidget {
  const _Unavailable();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.broken_image_outlined, color: AppColors.textSecondary),
          SizedBox(height: 4),
          Text('Image unavailable', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
        ],
      ),
    );
  }
}
