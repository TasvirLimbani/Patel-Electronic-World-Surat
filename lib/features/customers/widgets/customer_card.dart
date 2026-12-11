import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/customer.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/avatar.dart';
import '../../../shared/widgets/contact_buttons.dart';

/// Customer row (screen 8): avatar, name, phone, job count, pending amount.
class CustomerCard extends StatelessWidget {
  const CustomerCard({super.key, required this.customer, this.onTap});

  final Customer customer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final pending = customer.pendingAmount ?? 0;
    final jobs = customer.totalJobs;
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Row(
        children: [
          InitialsAvatar(name: customer.name, seed: customer.id),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Fmt.titleCase(customer.name),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: t.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(Fmt.phone(customer.phone), style: t.bodySmall),
                if (pending > 0) ...[
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.pending.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Pending ${Fmt.money(pending)}',
                      style: GoogleFonts.poppins(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFFB7791F),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (jobs != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Column(
                children: [
                  Text('$jobs', style: GoogleFonts.poppins(fontSize: 16, fontWeight: FontWeight.w700)),
                  Text(jobs == 1 ? 'Job' : 'Jobs', style: t.labelSmall),
                ],
              ),
            ),
          ContactIconButtons(phone: customer.phone, size: 32),
        ],
      ),
    );
  }
}
