import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/form_fields.dart';
import '../../../shared/widgets/network_picture.dart';

/// A photo chosen on the device, not yet uploaded.
class PickedImage {
  const PickedImage({required this.bytes, required this.fileName, required this.contentType});

  final Uint8List bytes;
  final String fileName;
  final String contentType;
}

/// Image section of the job form: pick from the gallery or take a photo,
/// preview it, change or remove it. Shows the job's current image when editing.
class JobImagePicker extends StatelessWidget {
  const JobImagePicker({
    super.key,
    required this.picked,
    required this.existingUrl,
    required this.existingFallbackUrl,
    required this.onPicked,
    required this.onRemove,
    this.enabled = true,
  });

  final PickedImage? picked;

  /// Current image of the job being edited (null when none or removed).
  final String? existingUrl;
  final String? existingFallbackUrl;
  final ValueChanged<PickedImage> onPicked;
  final VoidCallback onRemove;
  final bool enabled;

  Future<void> _pick(BuildContext context, ImageSource source) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final type = _contentType(file);
      onPicked(PickedImage(bytes: bytes, fileName: _fileName(file, type), contentType: type));
    } catch (_) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(source == ImageSource.camera
              ? 'Could not open the camera. Check camera permission.'
              : 'Could not open the gallery.'),
        ),
      );
    }
  }

  static String _contentType(XFile f) {
    final m = f.mimeType;
    if (m != null && m.startsWith('image/')) return m;
    final name = f.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.gif')) return 'image/gif';
    return 'image/jpeg';
  }

  static String _fileName(XFile f, String type) {
    var name = f.name.trim().replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    if (name.isEmpty) name = 'job-photo';
    if (!name.contains('.')) name = '$name.${type.split('/').last.replaceAll('jpeg', 'jpg')}';
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = picked != null || existingUrl != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const FieldLabel('Image (optional)'),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: hasImage ? _preview(context) : _choosers(context),
        ),
      ],
    );
  }

  Widget _preview(BuildContext context) {
    final image = picked != null
        ? ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.memory(picked!.bytes, height: 190, width: double.infinity, fit: BoxFit.cover),
          )
        : NetworkPicture(
            url: existingUrl!,
            fallbackUrl: existingFallbackUrl,
            height: 190,
            width: double.infinity,
          );
    return Column(
      key: const ValueKey('preview'),
      children: [
        Stack(
          children: [
            image,
            if (picked != null)
              Positioned(
                left: 10,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text('New photo · uploads on save',
                      style: TextStyle(color: Colors.white, fontSize: 11)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: enabled ? () => _pick(context, ImageSource.gallery) : null,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Change'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: enabled ? () => _pick(context, ImageSource.camera) : null,
                icon: const Icon(Icons.photo_camera_outlined, size: 18),
                label: const Text('Retake'),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              tooltip: 'Remove image',
              onPressed: enabled ? onRemove : null,
              style: IconButton.styleFrom(side: const BorderSide(color: AppColors.border)),
              icon: const Icon(Icons.delete_outline_rounded, color: AppColors.reject),
            ),
          ],
        ),
      ],
    );
  }

  Widget _choosers(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    Widget tile(IconData icon, String label, String sub, ImageSource source) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: enabled ? () => _pick(context, source) : null,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: primary.withValues(alpha: 0.25)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: primary),
                  ),
                  const SizedBox(height: 8),
                  Text(label, style: Theme.of(context).textTheme.titleSmall),
                  Text(sub, style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
          ),
        );
    return Row(
      key: const ValueKey('choose'),
      children: [
        tile(Icons.photo_library_outlined, 'Gallery', 'Choose a photo', ImageSource.gallery),
        const SizedBox(width: 12),
        tile(Icons.photo_camera_outlined, 'Camera', 'Take a photo', ImageSource.camera),
      ],
    );
  }
}
