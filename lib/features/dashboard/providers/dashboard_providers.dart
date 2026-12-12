import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/dashboard.dart';
import '../../../data/models/job.dart';
import '../../../data/services/job_service.dart';

/// Month shown in the dashboard's monthly section, as "YYYY-MM".
final dashboardMonthProvider =
    NotifierProvider<DashboardMonthController, String>(DashboardMonthController.new);

class DashboardMonthController extends Notifier<String> {
  @override
  String build() => Fmt.monthKey(DateTime.now());

  void select(String month) => state = month;
}

class DashboardData {
  const DashboardData({
    required this.currentMonthDaily,
    required this.selectedMonthDaily,
    required this.trend,
    required this.fetchedAt,
  });

  /// Daily rows for the current month (today's figures come from here).
  final DailyTotals currentMonthDaily;

  /// Daily rows for the month picked in the selector.
  final DailyTotals selectedMonthDaily;

  /// Last 12 months.
  final MonthlyTrend trend;
  final DateTime fetchedAt;

  PeriodTotals get today => currentMonthDaily.forDay(Fmt.dayKey(DateTime.now()));

  PeriodTotals monthTotals(String month) => trend.forMonth(month);
}

final dashboardProvider = FutureProvider<DashboardData>((ref) async {
  final repo = ref.watch(dashboardRepositoryProvider);
  final selected = ref.watch(dashboardMonthProvider);
  final current = Fmt.monthKey(DateTime.now());

  final results = await Future.wait<Object>([
    repo.daily(current),
    repo.monthly(),
    if (selected != current) repo.daily(selected),
  ]);
  final currentDaily = results[0] as DailyTotals;

  return DashboardData(
    currentMonthDaily: currentDaily,
    trend: results[1] as MonthlyTrend,
    selectedMonthDaily: results.length > 2 ? results[2] as DailyTotals : currentDaily,
    fetchedAt: DateTime.now(),
  );
});

/// Business totals for `'all'` or a year like `'2025'`. Separate from
/// [dashboardProvider] so changing the month doesn't refetch them.
final dashboardTotalProvider = FutureProvider.family<OverallTotals, String>((ref, year) {
  return ref.watch(dashboardRepositoryProvider).total(year);
});

/// First year offered in the business-totals year picker.
const int dashboardFirstYear = 2023;

/// The five most recent jobs.
final recentJobsProvider = FutureProvider<JobsPage>((ref) {
  return ref.watch(jobRepositoryProvider).list(page: 1, limit: 5);
});

/// The five most recent pending jobs (+ total pending count via pagination).
final pendingJobsProvider = FutureProvider<JobsPage>((ref) {
  return ref.watch(jobRepositoryProvider).list(page: 1, limit: 5, status: JobStatus.pending);
});
