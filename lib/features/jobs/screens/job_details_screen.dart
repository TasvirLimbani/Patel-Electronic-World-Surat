import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/providers/refresh.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/job.dart';
import '../../../shared/animations/entrance.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/contact_buttons.dart';
import '../../../shared/widgets/network_picture.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/sub_page_scaffold.dart';
import '../providers/jobs_providers.dart';
import '../widgets/invoice_button.dart';

/// Screen 5. Always reloads the job from `get_one.php`; a skeleton of the
/// same layout is shown until it arrives.
class JobDetailsScreen extends ConsumerStatefulWidget {
  const JobDetailsScreen({super.key, required this.jobId, this.initial});

  final int jobId;
  final Job? initial;

  @override
  ConsumerState<JobDetailsScreen> createState() => _JobDetailsScreenState();
}

class _JobDetailsScreenState extends ConsumerState<JobDetailsScreen> {
  bool _deleting = false;

  Future<void> _delete(Job job) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete job?',
      message: 'Job ${job.jobNumber.isEmpty ? '#${job.id}' : '#${job.jobNumber}'} for '
          '${Fmt.titleCase(job.ownerName)} will be permanently deleted.',
    );
    if (!ok || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(jobRepositoryProvider).delete(job.id);
      if (!mounted) return;
      refreshBusinessData(ref);
      showAppSnack(context, 'Job deleted');
      context.canPop() ? context.pop() : context.go('/jobs');
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showAppSnack(context, ApiException.describe(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(jobDetailProvider(widget.jobId));
    // Only show real data once the API answered: no swap/blink afterwards.
    final job = async.value;

    return SubPageScaffold(
      title: 'Job Details',
      navIndex: 1,
      fallbackPath: '/jobs',
      maxWidth: 760,
      actions: job == null
          ? null
          : [
              IconButton(
                tooltip: 'Edit job',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push('/jobs/${job.id}/edit'),
              ),
              IconButton(
                tooltip: 'Delete job',
                icon: _deleting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.delete_outline_rounded, color: AppColors.reject),
                onPressed: _deleting ? null : () => _delete(job),
              ),
            ],
      bottom: job == null
          ? null
          : PrimaryButton(
              label: 'Edit Job',
              icon: Icons.edit_rounded,
              onPressed: () => context.push('/jobs/${job.id}/edit'),
            ),
      body: job == null
          ? (async.hasError
              ? ErrorState(
                  error: async.error!,
                  onRetry: () => ref.invalidate(jobDetailProvider(widget.jobId)),
                )
              : const JobDetailsSkeleton())
          : Column(
              children: [
                RefreshBar(active: async.isLoading),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: () => ref.refresh(jobDetailProvider(widget.jobId).future),
                    child: ListView(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (async.hasError && !async.isLoading)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ErrorState(
                              error: async.error!,
                              compact: true,
                              onRetry: () => ref.invalidate(jobDetailProvider(widget.jobId)),
                            ),
                          ),
                        _InfoCard(job: job).entrance(key: const ValueKey('info')),
                        const SizedBox(height: 14),
                        AppCard(
                          child: Column(
                            children: [
                              ContactActionRow(phone: job.ownerPhone),
                              const SizedBox(height: 12),
                              InvoiceButton(customerName: job.ownerName, phone: job.ownerPhone),
                            ],
                          ),
                        )
                            .entrance(key: const ValueKey('contact'), index: 1),
                        const SizedBox(height: 14),
                        _ImageCard(job: job).entrance(key: const ValueKey('image'), index: 2),
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final t = Theme.of(context).textTheme;
    Widget row(String label, Widget value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Expanded(child: Text(label, style: t.bodySmall)),
              Flexible(child: Align(alignment: Alignment.centerRight, child: value)),
            ],
          ),
        );
    TextStyle v = t.bodyMedium!.copyWith(fontWeight: FontWeight.w500);
    Widget text(String s) => Text(s.isEmpty ? '—' : s, style: v, textAlign: TextAlign.right);

    return AppCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 10),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job.jobNumber.isEmpty ? 'No job number' : '#${job.jobNumber}',
                  style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700, color: primary),
                ),
              ),
              StatusBadge(statusRaw: job.statusRaw),
            ],
          ),
          const SizedBox(height: 8),
          const Divider(),
          row('Car Name', text(Fmt.titleCase(job.carName))),
          row('Owner Name', text(Fmt.titleCase(job.ownerName))),
          row('Phone', text(job.ownerPhone.isEmpty ? '' : Fmt.phone(job.ownerPhone))),
          row('Category', text(job.category)),
          row(
            'Amount',
            Text(
              Fmt.money(job.amount),
              style: GoogleFonts.poppins(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: job.status?.color ?? AppColors.textPrimary,
              ),
            ),
          ),
          row('Status', StatusBadge(statusRaw: job.statusRaw, solid: false)),
          row('Job Number', text(job.jobNumber)),
          row('Date & Time', text(Fmt.dateTime(job.createdAt))),
        ],
      ),
    );
  }
}

class _ImageCard extends StatelessWidget {
  const _ImageCard({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final url = job.displayImageUrl;
    final t = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Image', style: t.titleSmall),
          const SizedBox(height: 12),
          if (url != null)
            GestureDetector(
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => Dialog(
                  insetPadding: const EdgeInsets.all(16),
                  child: InteractiveViewer(
                    child: NetworkPicture(
                      url: url,
                      fallbackUrl: job.rawImageUrl,
                      fit: BoxFit.contain,
                      radius: 20,
                    ),
                  ),
                ),
              ),
              child: NetworkPicture(
                url: url,
                fallbackUrl: job.rawImageUrl,
                height: 200,
                width: double.infinity,
              ),
            )
          else if (job.hasImageReference)
            SelectableText('Reference: ${job.imageKey.isNotEmpty ? job.imageKey : job.image}',
                style: t.bodySmall)
          else
            Container(
              height: 90,
              width: double.infinity,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text('No image attached', style: t.bodySmall),
            ),
        ],
      ),
    );
  }
}
