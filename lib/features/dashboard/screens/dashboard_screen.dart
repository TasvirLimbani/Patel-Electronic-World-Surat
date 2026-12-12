import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/job.dart';
import '../../../shared/animations/entrance.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/ew_logo.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../providers/dashboard_providers.dart';
import '../widgets/dashboard_sections.dart';

/// Screen 3 (mobile) and 14 (desktop).
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  Future<void> _refresh(WidgetRef ref) async {
    ref.invalidate(dashboardProvider);
    ref.invalidate(dashboardTotalProvider);
    ref.invalidate(recentJobsProvider);
    ref.invalidate(pendingJobsProvider);
    try {
      await ref.read(dashboardProvider.future);
    } catch (_) {
      // Shown by the error state.
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final desktop = Breakpoints.isDesktop(context);
    final async = ref.watch(dashboardProvider);
    final month = ref.watch(dashboardMonthProvider);

    final greeting = _Greeting(
      desktop: desktop,
      fetchedAt: async.value?.fetchedAt,
      refreshing: async.isLoading && async.hasValue,
      onRefresh: () => _refresh(ref),
      months: async.value?.trend.months.map((m) => m.key).toList(),
    );

    Widget body;
    if (async.hasValue) {
      final data = async.value!;
      final monthTotals = data.monthTotals(month);
      final months = data.trend.months.map((m) => m.key).toList();
      // Shown above the cards; kept out of the indexed list (and keyed) so
      // it appearing doesn't rebuild and re-animate every card.
      final errorBanner = async.hasError && !async.isLoading
          ? Padding(
              key: const ValueKey('error'),
              padding: const EdgeInsets.only(bottom: 14),
              child: ErrorState(error: async.error!, compact: true, onRetry: () => _refresh(ref)),
            )
          : null;
      final sections = <Widget>[
        TodayStatsGrid(today: data.today, columns: desktop ? 4 : 2),
        MonthlyStatsCard(totals: monthTotals, months: months),
        const AllTimeTotalsCard(),
      ];

      if (desktop) {
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?errorBanner,
            for (var i = 0; i < sections.length; i++) ...[
              sections[i].entrance(key: ValueKey('s$i'), index: i),
              SizedBox(key: ValueKey('g$i'), height: 18),
            ],
            _row([
              (3, PerformanceCard(daily: data.selectedMonthDaily, chartHeight: 220)),
              (2, CashVsPendingCard(totals: monthTotals)),
            ]).entrance(key: const ValueKey('r4'), index: 4),
            const SizedBox(key: ValueKey('g4'), height: 18),
            _row([
              (3, RevenueCard(trend: data.trend, selectedMonth: month)),
              (2, const QuickActionsCard()),
            ]).entrance(key: const ValueKey('r5'), index: 5),
            const SizedBox(key: ValueKey('g5'), height: 18),
            _row([
              (1, JobsPreviewCard(
                title: 'Recent Jobs',
                provider: recentJobsProvider,
                emptyText: 'No jobs yet',
              )),
              (1, JobsPreviewCard(
                title: 'Pending Jobs',
                provider: pendingJobsProvider,
                emptyText: 'No pending jobs 🎉',
                viewAllStatus: JobStatus.pending,
              )),
            ]).entrance(key: const ValueKey('r6'), index: 6),
          ],
        );
      } else {
        final all = <Widget>[
          ...sections,
          PerformanceCard(daily: data.selectedMonthDaily),
          CashVsPendingCard(totals: monthTotals),
          RevenueCard(trend: data.trend, selectedMonth: month),
          const QuickActionsCard(),
          JobsPreviewCard(
            title: 'Recent Jobs',
            provider: recentJobsProvider,
            emptyText: 'No jobs yet',
          ),
          JobsPreviewCard(
            title: 'Pending Jobs',
            provider: pendingJobsProvider,
            emptyText: 'No pending jobs 🎉',
            viewAllStatus: JobStatus.pending,
          ),
        ];
        body = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?errorBanner,
            for (var i = 0; i < all.length; i++) ...[
              all[i].entrance(key: ValueKey('s$i'), index: i),
              SizedBox(key: ValueKey('g$i'), height: 14),
            ],
          ],
        );
      }
    } else if (async.hasError) {
      body = Padding(
        padding: const EdgeInsets.only(top: 40),
        child: ErrorState(error: async.error!, onRetry: () => _refresh(ref)),
      );
    } else {
      body = const _DashboardSkeleton();
    }

    final padding = desktop
        ? const EdgeInsets.fromLTRB(32, 0, 32, 100)
        : const EdgeInsets.fromLTRB(16, 4, 16, 110);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: RefreshIndicator(
        onRefresh: () => _refresh(ref),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(child: greeting),
            SliverPadding(
              padding: padding,
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: Breakpoints.maxContentWidth),
                    child: body,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(List<(int, Widget)> items) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(width: 18),
            Expanded(flex: items[i].$1, child: items[i].$2),
          ],
        ],
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({
    required this.desktop,
    required this.fetchedAt,
    required this.refreshing,
    required this.onRefresh,
    required this.months,
  });

  final bool desktop;
  final DateTime? fetchedAt;
  final bool refreshing;
  final VoidCallback onRefresh;
  final List<String>? months;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final welcome = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Welcome Back! 👋', style: t.titleLarge?.copyWith(fontSize: desktop ? 24 : 20)),
        const SizedBox(height: 2),
        Text(Fmt.dateLong(DateTime.now()), style: t.bodySmall),
        const SizedBox(height: 4),
        UpdatedLabel(at: fetchedAt, refreshing: refreshing),
      ],
    );
    final refresh = IconButton(
      tooltip: 'Refresh',
      onPressed: refreshing ? null : onRefresh,
      icon: const Icon(Icons.refresh_rounded),
    );

    if (desktop) {
      return Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Breakpoints.maxContentWidth + 64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 28, 32, 20),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: welcome),
                if (months != null) MonthSelector(months: months!),
                const SizedBox(width: 8),
                refresh,
              ],
            ),
          ),
        ),
      );
    }
    return Container(
      color: AppColors.white,
      margin: const EdgeInsets.only(bottom: 14),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 6, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const EwLogo(markSize: 30, horizontal: true),
                  const Spacer(),
                  refresh,
                ],
              ),
              const SizedBox(height: 14),
              welcome,
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardSkeleton extends StatelessWidget {
  const _DashboardSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Row(children: [
          Expanded(child: SkeletonCard(height: 74)),
          SizedBox(width: 12),
          Expanded(child: SkeletonCard(height: 74)),
        ]),
        SizedBox(height: 12),
        Row(children: [
          Expanded(child: SkeletonCard(height: 74)),
          SizedBox(width: 12),
          Expanded(child: SkeletonCard(height: 74)),
        ]),
        SizedBox(height: 14),
        SkeletonCard(height: 130),
        SizedBox(height: 14),
        SkeletonCard(height: 240),
      ],
    );
  }
}
