import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/dashboard.dart';
import '../../../data/models/job.dart';
import '../../../data/services/job_service.dart';
import '../../../shared/animations/pressable.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../jobs/providers/jobs_providers.dart';
import '../../jobs/widgets/job_card.dart';
import '../providers/dashboard_providers.dart';
import 'dashboard_charts.dart';

/// Month dropdown fed by the months returned from `dashboard/monthly.php`.
class MonthSelector extends ConsumerWidget {
  const MonthSelector({super.key, required this.months});

  final List<String> months;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(dashboardMonthProvider);
    final options = {...months.reversed, selected}.toList();
    return PopupMenuButton<String>(
      tooltip: 'Choose month',
      initialValue: selected,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      color: AppColors.white,
      onSelected: (m) => ref.read(dashboardMonthProvider.notifier).select(m),
      itemBuilder: (_) => [
        for (final m in options) PopupMenuItem(value: m, child: Text(Fmt.monthKeyLong(m))),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(10),
          color: AppColors.white,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              Fmt.monthKeyLong(selected),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textPrimary),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

/// The four "today" cards.
class TodayStatsGrid extends ConsumerWidget {
  const TodayStatsGrid({super.key, required this.today, required this.columns});

  final PeriodTotals today;
  final int columns;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Theme.of(context).colorScheme.primary;
    final cards = [
      StatCard(
        icon: Icons.assignment_rounded,
        color: primary,
        label: 'Total Jobs Today',
        value: Fmt.count(today.totalJobs),
        onTap: () => _openJobs(context, ref, null),
      ),
      StatCard(
        icon: Icons.currency_rupee_rounded,
        color: AppColors.success,
        label: "Today's Total Amount",
        value: Fmt.money(today.totalAmount),
      ),
      StatCard(
        icon: Icons.account_balance_wallet_rounded,
        color: const Color(0xFF14B8A6),
        label: 'Cash Received',
        value: Fmt.money(today.cashAmount),
        onTap: () => _openJobs(context, ref, JobStatus.cash),
      ),
      StatCard(
        icon: Icons.schedule_rounded,
        color: AppColors.pending,
        label: 'Pending Amount',
        value: Fmt.money(today.pendingAmount),
        onTap: () => _openJobs(context, ref, JobStatus.pending),
      ),
    ];
    return LayoutBuilder(builder: (context, c) {
      const gap = 12.0;
      final w = (c.maxWidth - gap * (columns - 1)) / columns;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [for (final card in cards) SizedBox(width: w, child: card)],
      );
    });
  }
}

void _openJobs(BuildContext context, WidgetRef ref, JobStatus? status) {
  ref.read(jobsListProvider.notifier).setStatus(status);
  context.go('/jobs');
}

/// "Monthly Statistics" card.
class MonthlyStatsCard extends StatelessWidget {
  const MonthlyStatsCard({super.key, required this.totals, required this.months});

  final PeriodTotals totals;
  final List<String> months;

  @override
  Widget build(BuildContext context) {
    final cells = [
      MiniStat(label: 'Total Jobs', value: Fmt.count(totals.totalJobs)),
      MiniStat(label: 'Total Amount', value: Fmt.money(totals.totalAmount)),
      MiniStat(label: 'Cash Amount', value: Fmt.money(totals.cashAmount), valueColor: AppColors.success),
      MiniStat(
        label: 'Pending Amount',
        value: Fmt.money(totals.pendingAmount),
        valueColor: AppColors.pending,
      ),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHeader(title: 'Monthly Statistics', trailing: MonthSelector(months: months)),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final perRow = c.maxWidth < 380 ? 2 : 4;
            final w = (c.maxWidth - 10 * (perRow - 1)) / perRow;
            return Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (final cell in cells)
                  Container(
                    width: w,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: cell,
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// Business summary from `dashboard/total.php?year=…`, shown under the
/// monthly statistics. A dropdown switches between all time and each year
/// from [dashboardFirstYear] to the current year.
class AllTimeTotalsCard extends ConsumerStatefulWidget {
  const AllTimeTotalsCard({super.key});

  @override
  ConsumerState<AllTimeTotalsCard> createState() => _AllTimeTotalsCardState();
}

class _AllTimeTotalsCardState extends ConsumerState<AllTimeTotalsCard> {
  String _year = 'all';
  OverallTotals? _last;

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(dashboardTotalProvider(_year));
    final primary = Theme.of(context).colorScheme.primary;
    final now = DateTime.now().year;
    final years = [
      'all',
      for (var y = now; y >= dashboardFirstYear; y--) '$y',
    ];
    if (async.hasValue) _last = async.value;

    final picker = _YearPicker(
      year: _year,
      years: years,
      onSelected: (y) => setState(() => _year = y),
    );

    // Keep showing the previous figures while another year loads.
    final shown = async.value ?? _last;
    if (shown == null) {
      if (async.hasError) {
        return AppCard(
          child: ErrorState(
            error: async.error!,
            compact: true,
            onRetry: () => ref.invalidate(dashboardTotalProvider(_year)),
          ),
        );
      }
      return const SkeletonCard(height: 230);
    }
    return _AllTimeBody(
      totals: shown,
      primary: primary,
      title: _year == 'all' ? 'All-time Business' : '$_year Business',
      picker: picker,
      loading: async.isLoading,
      error: async.hasError && !async.isLoading
          ? () => ref.invalidate(dashboardTotalProvider(_year))
          : null,
    );
  }
}

class _YearPicker extends StatelessWidget {
  const _YearPicker({required this.year, required this.years, required this.onSelected});

  final String year;
  final List<String> years;
  final ValueChanged<String> onSelected;

  static String label(String y) => y == 'all' ? 'All time' : y;

  static const double _itemHeight = 44;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return PopupMenuButton<String>(
      tooltip: 'Choose year',
      initialValue: year,
      // Show at most 4 items; the rest scroll.
      constraints: const BoxConstraints(minWidth: 140, maxHeight: 4 * _itemHeight + 16),
      position: PopupMenuPosition.under,
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: onSelected,
      itemBuilder: (_) => [
        for (final y in years)
          PopupMenuItem(
            value: y,
            height: _itemHeight,
            child: Row(children: [
              Expanded(child: Text(label(y))),
              if (y == year) const Icon(Icons.check_rounded, size: 18),
            ]),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.only(left: 12, right: 6, top: 5, bottom: 5),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(label(year),
              style: t.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: Colors.white),
        ]),
      ),
    );
  }
}

class _AllTimeBody extends StatelessWidget {
  const _AllTimeBody({
    required this.totals,
    required this.primary,
    required this.title,
    required this.picker,
    required this.loading,
    required this.error,
  });

  final OverallTotals totals;
  final Color primary;
  final String title;
  final Widget picker;
  final bool loading;

  /// Retry callback when the selected year failed to load.
  final VoidCallback? error;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final white70 = Colors.white.withValues(alpha: 0.78);
    final pct = (totals.collectedRatio * 100).round();

    Widget chip(IconData icon, String label, String value, Color dot) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(color: dot, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: t.labelSmall?.copyWith(color: white70)),
                  ),
                ]),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(value,
                      style: t.titleSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
                ),
              ],
            ),
          ),
        );

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: AppColors.brandGradient(primary),
        borderRadius: BorderRadius.circular(16),
        boxShadow: AppColors.glow(primary),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.insights_rounded, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(title, style: t.titleSmall?.copyWith(color: Colors.white)),
            ),
            if (loading)
              const Padding(
                padding: EdgeInsets.only(right: 8),
                child: SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                ),
              ),
            picker,
          ]),
          if (error != null) ...[
            const SizedBox(height: 10),
            InkWell(
              onTap: error,
              child: Text('Could not load this year · Tap to retry',
                  style: t.labelSmall?.copyWith(color: Colors.white, decoration: TextDecoration.underline,
                      decorationColor: Colors.white)),
            ),
          ],
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Text('Total Amount', style: t.bodySmall?.copyWith(color: white70))),
            Text('${Fmt.count(totals.totalJobs)} jobs',
                style: t.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              Fmt.money(totals.totalAmount),
              style: t.headlineMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 30,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text('Avg. ${Fmt.money(totals.averageJobValue.roundToDouble())} per job',
              style: t.labelSmall?.copyWith(color: white70)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: Text('Collected', style: t.labelSmall?.copyWith(color: white70)),
            ),
            Text('$pct%',
                style: t.labelSmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: totals.collectedRatio),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (_, v, _) => LinearProgressIndicator(
                value: v,
                minHeight: 8,
                color: const Color(0xFF5BE49B),
                backgroundColor: AppColors.pending.withValues(alpha: 0.55),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(children: [
            chip(Icons.payments_outlined, 'Cash', Fmt.money(totals.cashAmount), const Color(0xFF5BE49B)),
            const SizedBox(width: 8),
            chip(Icons.schedule_rounded, 'Pending', Fmt.money(totals.pendingAmount), AppColors.pending),
            const SizedBox(width: 8),
            chip(Icons.block_rounded, 'Rejected', Fmt.count(totals.rejectedJobs), const Color(0xFFFF8A8A)),
          ]),
        ],
      ),
    );
  }
}

class PerformanceCard extends StatefulWidget {
  const PerformanceCard({super.key, required this.daily, this.chartHeight = 190});

  final DailyTotals daily;
  final double chartHeight;

  @override
  State<PerformanceCard> createState() => _PerformanceCardState();
}

class _PerformanceCardState extends State<PerformanceCard> {
  PerformanceMetric _metric = PerformanceMetric.jobs;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHeader(
            title: 'Monthly Job Performance',
            subtitle: Fmt.monthKeyLong(widget.daily.month),
            trailing: SegmentedButton<PerformanceMetric>(
              showSelectedIcon: false,
              style: SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                textStyle: const TextStyle(fontSize: 11),
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              segments: const [
                ButtonSegment(value: PerformanceMetric.jobs, label: Text('Jobs')),
                ButtonSegment(value: PerformanceMetric.amount, label: Text('Amount')),
              ],
              selected: {_metric},
              onSelectionChanged: (s) => setState(() => _metric = s.first),
            ),
          ),
          const SizedBox(height: 16),
          PerformanceLineChart(daily: widget.daily, metric: _metric, height: widget.chartHeight),
        ],
      ),
    );
  }
}

class CashVsPendingCard extends StatelessWidget {
  const CashVsPendingCard({super.key, required this.totals});

  final PeriodTotals totals;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHeader(title: 'Cash vs Pending', subtitle: Fmt.monthKeyLong(totals.key)),
          const SizedBox(height: 16),
          CashPendingDonut(totals: totals),
        ],
      ),
    );
  }
}

class RevenueCard extends StatelessWidget {
  const RevenueCard({super.key, required this.trend, required this.selectedMonth});

  final MonthlyTrend trend;
  final String selectedMonth;

  @override
  Widget build(BuildContext context) {
    final total = trend.months.fold<double>(0, (s, m) => s + m.totalAmount);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHeader(
            title: 'Monthly Revenue',
            subtitle: 'Last ${trend.months.length} months · ${Fmt.money(total)}',
            trailing: const Wrap(spacing: 10, children: [
              ChartLegendDot(color: AppColors.success, label: 'Cash'),
              ChartLegendDot(color: AppColors.pending, label: 'Pending'),
            ]),
          ),
          const SizedBox(height: 16),
          RevenueBarChart(trend: trend, highlightMonth: selectedMonth),
        ],
      ),
    );
  }
}

class QuickActionsCard extends ConsumerWidget {
  const QuickActionsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final primary = Theme.of(context).colorScheme.primary;
    final actions = [
      (Icons.assignment_add, 'Add Job', primary, () => context.push('/jobs/new')),
      (
        Icons.person_add_alt_1_rounded,
        'Add Customer',
        AppColors.success,
        () => context.push('/customers/new')
      ),
      (
        Icons.pending_actions_rounded,
        'Pending Jobs',
        AppColors.pending,
        () => _openJobs(context, ref, JobStatus.pending)
      ),
      (Icons.people_alt_rounded, 'Customers', AppColors.purple, () => context.go('/customers')),
    ];
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardHeader(title: 'Quick Actions'),
          const SizedBox(height: 14),
          LayoutBuilder(builder: (context, c) {
            final w = (c.maxWidth - 30) / 4;
            return Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final a in actions)
                  SizedBox(
                    width: w,
                    child: Pressable(
                      onTap: a.$4,
                      child: Column(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: a.$3.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(a.$1, color: a.$3),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            a.$2,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w500,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          }),
        ],
      ),
    );
  }
}

/// "Recent Jobs" / "Pending Jobs" list card.
class JobsPreviewCard extends ConsumerWidget {
  const JobsPreviewCard({
    super.key,
    required this.title,
    required this.provider,
    required this.emptyText,
    this.viewAllStatus,
  });

  final String title;
  final FutureProvider<JobsPage> provider;
  final String emptyText;
  final JobStatus? viewAllStatus;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(provider);
    final count = async.value?.pagination.total;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHeader(
            title: count == null ? title : '$title ($count)',
            trailing: TextButton(
              onPressed: () => _openJobs(context, ref, viewAllStatus),
              child: const Text('View all'),
            ),
          ),
          const SizedBox(height: 8),
          async.when(
            skipLoadingOnRefresh: true,
            loading: () => const Column(children: [
              JobCardSkeleton(dense: true),
              SizedBox(height: 10),
              JobCardSkeleton(dense: true),
              SizedBox(height: 10),
            ]),
            error: (e, _) => ErrorState(error: e, compact: true, onRetry: () => ref.invalidate(provider)),
            data: (page) => page.items.isEmpty
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                    child: Center(
                      child: Text(emptyText, style: Theme.of(context).textTheme.bodySmall),
                    ),
                  )
                : Column(
                    children: [
                      for (final job in page.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: JobCard(
                            job: job,
                            dense: true,
                            onTap: () => context.push('/jobs/${job.id}', extra: job),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
