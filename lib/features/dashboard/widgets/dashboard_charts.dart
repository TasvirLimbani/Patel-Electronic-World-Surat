import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/dashboard.dart';

TextStyle _axis() => GoogleFonts.poppins(fontSize: 10, color: AppColors.textSecondary);

enum PerformanceMetric { jobs, amount }

/// "Monthly Job Performance": one point per day of the selected month.
/// Days missing from `daily.php` had no jobs, so they are plotted as 0.
class PerformanceLineChart extends StatelessWidget {
  const PerformanceLineChart({
    super.key,
    required this.daily,
    required this.metric,
    this.height = 190,
  });

  final DailyTotals daily;
  final PerformanceMetric metric;
  final double height;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final month = Fmt.monthKeyToDate(daily.month);
    if (month == null) return SizedBox(height: height);

    final now = DateTime.now();
    final isCurrent = month.year == now.year && month.month == now.month;
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);
    final lastDay = isCurrent ? now.day : daysInMonth;

    final byDay = {for (final d in daily.days) DateTime.tryParse(d.key)?.day: d};
    final spots = <FlSpot>[
      for (var day = 1; day <= lastDay; day++)
        FlSpot(
          day.toDouble(),
          metric == PerformanceMetric.jobs
              ? (byDay[day]?.totalJobs ?? 0).toDouble()
              : (byDay[day]?.totalAmount ?? 0),
        ),
    ];
    final maxY = spots.fold<double>(0, (m, s) => math.max(m, s.y));
    final niceMax = _niceCeil(maxY == 0 ? (metric == PerformanceMetric.jobs ? 4 : 1000) : maxY * 1.15);

    return SizedBox(
      height: height,
      child: LineChart(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        LineChartData(
          minX: 1,
          maxX: daysInMonth.toDouble(),
          minY: 0,
          maxY: niceMax,
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: niceMax / 4,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.divider, strokeWidth: 1, dashArray: [4, 4]),
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: metric == PerformanceMetric.jobs ? 28 : 40,
                interval: niceMax / 4,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    metric == PerformanceMetric.jobs ? v.toInt().toString() : _short(v),
                    style: _axis(),
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 7,
                getTitlesWidget: (v, meta) {
                  final d = v.toInt();
                  if (d < 1 || d > daysInMonth) return const SizedBox.shrink();
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(DateFormat('MMM d').format(DateTime(month.year, month.month, d)),
                        style: _axis()),
                  );
                },
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppColors.textPrimary,
              getTooltipItems: (spots) => spots.map((s) {
                final date = DateFormat('d MMM').format(DateTime(month.year, month.month, s.x.toInt()));
                final value = metric == PerformanceMetric.jobs
                    ? '${s.y.toInt()} jobs'
                    : Fmt.money(s.y);
                return LineTooltipItem(
                  '$date\n$value',
                  GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w500),
                );
              }).toList(),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: true,
              preventCurveOverShooting: true,
              color: primary,
              barWidth: 2.6,
              dotData: FlDotData(
                show: true,
                checkToShowDot: (spot, bar) => spot == bar.spots.last,
                getDotPainter: (spot, _, _, _) => FlDotCirclePainter(
                  radius: 4,
                  color: Colors.white,
                  strokeWidth: 2.5,
                  strokeColor: primary,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [primary.withValues(alpha: 0.22), primary.withValues(alpha: 0.0)],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "Cash vs Pending" donut for a month's totals.
class CashPendingDonut extends StatelessWidget {
  const CashPendingDonut({super.key, required this.totals, this.size = 150});

  final PeriodTotals totals;
  final double size;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final cash = totals.cashAmount;
    final pending = totals.pendingAmount;
    final sum = cash + pending;
    final empty = sum <= 0;
    String pct(double v) => empty ? '0%' : '${(v / sum * 100).round()}%';

    final chart = SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          PieChart(
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            PieChartData(
              startDegreeOffset: -90,
              sectionsSpace: empty ? 0 : 3,
              centerSpaceRadius: size * 0.33,
              sections: empty
                  ? [PieChartSectionData(value: 1, color: AppColors.divider, radius: size * 0.13, showTitle: false)]
                  : [
                      PieChartSectionData(
                        value: cash,
                        color: AppColors.success,
                        radius: size * 0.13,
                        showTitle: false,
                      ),
                      PieChartSectionData(
                        value: pending,
                        color: AppColors.pending,
                        radius: size * 0.13,
                        showTitle: false,
                      ),
                    ],
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                Fmt.count(totals.totalJobs),
                style: GoogleFonts.poppins(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              Text('Total Jobs', style: t.labelSmall),
            ],
          ),
        ],
      ),
    );

    Widget legend(Color c, String label, double v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: c, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: t.labelSmall),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${Fmt.money(v)}  (${pct(v)})',
                        style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );

    return Row(
      children: [
        chart,
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              legend(AppColors.success, 'Cash', cash),
              legend(AppColors.pending, 'Pending', pending),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Monthly Revenue": stacked cash + pending bars for the last 12 months.
class RevenueBarChart extends StatelessWidget {
  const RevenueBarChart({super.key, required this.trend, this.highlightMonth, this.height = 200});

  final MonthlyTrend trend;
  final String? highlightMonth;
  final double height;

  @override
  Widget build(BuildContext context) {
    final months = trend.months;
    if (months.isEmpty) return SizedBox(height: height);
    final maxY = months.fold<double>(0, (m, e) => math.max(m, e.cashAmount + e.pendingAmount));
    final niceMax = _niceCeil(maxY == 0 ? 1000 : maxY * 1.12);

    return SizedBox(
      height: height,
      child: BarChart(
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        BarChartData(
          maxY: niceMax,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: niceMax / 4,
            getDrawingHorizontalLine: (_) =>
                const FlLine(color: AppColors.divider, strokeWidth: 1, dashArray: [4, 4]),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                interval: niceMax / 4,
                getTitlesWidget: (v, meta) =>
                    SideTitleWidget(meta: meta, child: Text(_short(v), style: _axis())),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= months.length) return const SizedBox.shrink();
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(Fmt.monthKeyShort(months[i].key), style: _axis()),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.textPrimary,
              getTooltipItem: (group, _, _, _) {
                final m = months[group.x];
                return BarTooltipItem(
                  '${Fmt.monthKeyLong(m.key)}\n',
                  GoogleFonts.poppins(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
                  children: [
                    TextSpan(
                      text: 'Total ${Fmt.money(m.totalAmount)}\n'
                          'Cash ${Fmt.money(m.cashAmount)}\n'
                          'Pending ${Fmt.money(m.pendingAmount)}',
                      style: GoogleFonts.poppins(color: Colors.white70, fontSize: 10.5),
                    ),
                  ],
                );
              },
            ),
          ),
          barGroups: [
            for (var i = 0; i < months.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: months[i].cashAmount + months[i].pendingAmount,
                    width: 14,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                    rodStackItems: [
                      BarChartRodStackItem(0, months[i].cashAmount,
                          AppColors.success.withValues(alpha: _alpha(months[i].key))),
                      BarChartRodStackItem(
                        months[i].cashAmount,
                        months[i].cashAmount + months[i].pendingAmount,
                        AppColors.pending.withValues(alpha: _alpha(months[i].key)),
                      ),
                    ],
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  double _alpha(String key) => highlightMonth == null || highlightMonth == key ? 1 : 0.55;
}

String _short(double v) {
  if (v >= 100000) return '${(v / 100000).toStringAsFixed(v % 100000 == 0 ? 0 : 1)}L';
  if (v >= 1000) return '${(v / 1000).toStringAsFixed(v % 1000 == 0 ? 0 : 1)}k';
  return v.toInt().toString();
}

/// Rounds up to a value that divides into 4 readable gridlines.
double _niceCeil(double v) {
  if (v <= 4) return 4;
  final magnitude = math.pow(10, (math.log(v / 4) / math.ln10).floor()).toDouble();
  final step = ((v / 4) / magnitude).ceil() * magnitude;
  return step * 4;
}

class ChartLegendDot extends StatelessWidget {
  const ChartLegendDot({super.key, required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
