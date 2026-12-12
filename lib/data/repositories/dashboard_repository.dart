import '../models/dashboard.dart';
import '../services/dashboard_service.dart';

class DashboardRepository {
  DashboardRepository(this._service);

  final DashboardService _service;

  Future<DailyTotals> daily(String month) => _service.daily(month: month);

  Future<MonthlyTrend> monthly() => _service.monthly();

  Future<OverallTotals> total(String year) => _service.total(year: year);
}
