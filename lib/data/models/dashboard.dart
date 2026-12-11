import '../../core/utils/json_utils.dart';

/// Shared shape of one row of `dashboard/daily.php` and `dashboard/monthly.php`.
class PeriodTotals {
  const PeriodTotals({
    required this.key,
    required this.totalJobs,
    required this.totalAmount,
    required this.pendingAmount,
    required this.cashAmount,
  });

  /// "2026-12-10" for a day, "2026-12" for a month.
  final String key;
  final int totalJobs;
  final double totalAmount;
  final double pendingAmount;
  final double cashAmount;

  static PeriodTotals zero(String key) =>
      PeriodTotals(key: key, totalJobs: 0, totalAmount: 0, pendingAmount: 0, cashAmount: 0);

  factory PeriodTotals.fromJson(Map<String, dynamic> json, String keyField) => PeriodTotals(
        key: asString(json[keyField]),
        totalJobs: asInt(json['total_jobs']),
        totalAmount: asDouble(json['total_amount']),
        pendingAmount: asDouble(json['pending_amount']),
        cashAmount: asDouble(json['cash_amount']),
      );
}

/// `dashboard/daily.php` — one row per day that had jobs in [month].
class DailyTotals {
  const DailyTotals({required this.month, required this.days});

  final String month;
  final List<PeriodTotals> days;

  PeriodTotals forDay(String dayKey) =>
      days.firstWhere((d) => d.key == dayKey, orElse: () => PeriodTotals.zero(dayKey));

  factory DailyTotals.fromJson(Map<String, dynamic> json) => DailyTotals(
        month: asString(json['month']),
        days: asMapList(json['items']).map((e) => PeriodTotals.fromJson(e, 'day')).toList(),
      );
}

/// `dashboard/monthly.php` — the trailing 12 months, oldest first.
class MonthlyTrend {
  const MonthlyTrend({required this.monthCount, required this.months});

  final int monthCount;
  final List<PeriodTotals> months;

  PeriodTotals forMonth(String monthKey) =>
      months.firstWhere((m) => m.key == monthKey, orElse: () => PeriodTotals.zero(monthKey));

  factory MonthlyTrend.fromJson(Map<String, dynamic> json) => MonthlyTrend(
        monthCount: asInt(json['months']),
        months: asMapList(json['items']).map((e) => PeriodTotals.fromJson(e, 'month')).toList(),
      );
}
