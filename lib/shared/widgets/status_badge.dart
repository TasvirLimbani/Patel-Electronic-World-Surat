import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/job.dart';

/// Pill badge: Pending (orange), Cash (green), Reject (red).
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.statusRaw, this.solid = true});

  final String statusRaw;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final status = JobStatus.fromApi(statusRaw);
    final color = status?.color ?? AppColors.textSecondary;
    final label = status?.label ?? (statusRaw.isEmpty ? '—' : Fmt.titleCase(statusRaw));
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: solid ? color : color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: solid ? Colors.white : color,
        ),
      ),
    );
  }
}
