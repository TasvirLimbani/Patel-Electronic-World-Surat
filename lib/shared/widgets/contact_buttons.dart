import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/contact_launcher.dart';

const Color whatsAppGreen = Color(0xFF25D366);

/// Small round Call / WhatsApp icon buttons.
class ContactIconButtons extends StatelessWidget {
  const ContactIconButtons({super.key, required this.phone, this.size = 34});

  final String phone;
  final double size;

  @override
  Widget build(BuildContext context) {
    if (phone.trim().isEmpty) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundIcon(
          icon: Icons.call_rounded,
          color: Theme.of(context).colorScheme.primary,
          size: size,
          tooltip: 'Call',
          onTap: () => ContactLauncher.call(context, phone),
        ),
        const SizedBox(width: 8),
        _RoundIcon(
          icon: Icons.chat_rounded,
          color: whatsAppGreen,
          size: size,
          tooltip: 'WhatsApp',
          onTap: () => ContactLauncher.whatsApp(context, phone),
        ),
      ],
    );
  }
}

class _RoundIcon extends StatelessWidget {
  const _RoundIcon({
    required this.icon,
    required this.color,
    required this.size,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final double size;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: color.withValues(alpha: 0.1),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, size: size * 0.5, color: color),
          ),
        ),
      ),
    );
  }
}

/// Full-width Call + WhatsApp buttons for detail screens.
class ContactActionRow extends StatelessWidget {
  const ContactActionRow({super.key, required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: phone.isEmpty ? null : () => ContactLauncher.call(context, phone),
            icon: const Icon(Icons.call_rounded, size: 18),
            label: const Text('Call'),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: phone.isEmpty ? null : () => ContactLauncher.whatsApp(context, phone),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFF128C7E),
              side: BorderSide(color: whatsAppGreen.withValues(alpha: 0.5)),
              backgroundColor: whatsAppGreen.withValues(alpha: 0.06),
            ),
            icon: const Icon(Icons.chat_rounded, size: 18),
            label: const Text('WhatsApp'),
          ),
        ),
      ],
    );
  }
}

/// Muted helper used where a value is missing.
const TextStyle mutedStyle = TextStyle(color: AppColors.textSecondary);
