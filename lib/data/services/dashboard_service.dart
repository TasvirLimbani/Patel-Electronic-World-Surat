import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/json_utils.dart';
import '../models/dashboard.dart';

/// Endpoints 7–8: dashboard.
class DashboardService {
  DashboardService(this._api);

  final ApiClient _api;

  /// GET dashboard/daily.php — defaults to the current month; `month=YYYY-MM`
  /// selects another.
  Future<DailyTotals> daily({String? month}) async {
    final data = await _api.get(ApiConstants.dashboardDaily, query: {'month': month});
    return DailyTotals.fromJson(asMap(data));
  }

  /// GET dashboard/monthly.php — the trailing 12 months.
  Future<MonthlyTrend> monthly() async {
    final data = await _api.get(ApiConstants.dashboardMonthly);
    return MonthlyTrend.fromJson(asMap(data));
  }

  /// GET dashboard/total.php?year=all|YYYY — totals for one year or all time.
  Future<OverallTotals> total({String year = 'all'}) async {
    final data = await _api.get(ApiConstants.dashboardTotal, query: {'year': year});
    return OverallTotals.fromJson(asMap(data));
  }
}
