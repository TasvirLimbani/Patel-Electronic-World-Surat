import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/job.dart';
import '../../../shared/animations/pressable.dart';
import '../../../shared/widgets/status_badge.dart';

/// White job card with a status-coloured accent line (screen 4).
class JobCard extends StatelessWidget {
  const JobCard({super.key, required this.job, this.onTap, this.dense = false});

  final Job job;
  final VoidCallback? onTap;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final primary = Theme.of(context).colorScheme.primary;
    final accent = job.status?.color ?? AppColors.textSecondary;
    final title = [
      if (job.carName.isNotEmpty) Fmt.titleCase(job.carName),
      if (job.category.isNotEmpty) job.category,
    ].join(' – ');

    return Pressable(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
          boxShadow: AppColors.softShadow,
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: accent),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(14, dense ? 10 : 13, 14, dense ? 10 : 13),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              job.jobNumber.isEmpty ? 'No job number' : '#${job.jobNumber}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: job.jobNumber.isEmpty ? AppColors.textSecondary : primary,
                              ),
                            ),
                          ),
                          if (job.createdAt != null)
                            Text(
                              '${Fmt.relativeDay(job.createdAt)}, ${Fmt.time(job.createdAt)}',
                              style: t.labelSmall,
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        title.isEmpty ? '—' : title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.titleSmall?.copyWith(fontSize: 14),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          if (job.ownerName.isNotEmpty) Fmt.titleCase(job.ownerName),
                          if (job.ownerPhone.isNotEmpty) Fmt.phone(job.ownerPhone),
                        ].join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.bodySmall,
                      ),
                      SizedBox(height: dense ? 6 : 8),
                      Row(
                        children: [
                          Text(
                            Fmt.money(job.amount),
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const Spacer(),
                          StatusBadge(statusRaw: job.statusRaw),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
