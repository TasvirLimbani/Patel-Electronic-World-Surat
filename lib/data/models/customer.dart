import '../../core/utils/json_utils.dart';
import 'job.dart';

/// A customer. `totalJobs` and `pendingAmount` are only present in the list
/// endpoint (`customers/get.php`).
class Customer {
  const Customer({
    required this.id,
    required this.name,
    required this.phone,
    this.address,
    this.notes,
    this.createdAt,
    this.updatedAt,
    this.totalJobs,
    this.pendingAmount,
  });

  final int id;
  final String name;
  final String phone;
  final String? address;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final int? totalJobs;
  final double? pendingAmount;

  factory Customer.fromJson(Map<String, dynamic> json) => Customer(
        id: asInt(json['id']),
        name: asString(json['name']),
        phone: asString(json['phone']),
        address: asStringOrNull(json['address']),
        notes: asStringOrNull(json['notes']),
        createdAt: asDateTime(json['created_at']),
        updatedAt: asDateTime(json['updated_at']),
        totalJobs: asIntOrNull(json['total_jobs']),
        pendingAmount: asDoubleOrNull(json['pending_amount']),
      );
}

/// Body for `customers/add.php` and `customers/edit.php`.
class CustomerInput {
  const CustomerInput({
    required this.name,
    required this.phone,
    required this.address,
    required this.notes,
  });

  final String name;
  final String phone;
  final String address;
  final String notes;

  Map<String, dynamic> toJson() => {
        'name': name,
        'phone': phone,
        'address': address,
        'notes': notes,
      };
}

/// One row of `monthly_report` in `customers/get_one.php`.
class CustomerMonthReport {
  const CustomerMonthReport({
    required this.month,
    required this.totalJobs,
    required this.totalAmount,
    required this.pendingAmount,
    required this.cashAmount,
    required this.rejectAmount,
    required this.pendingJobs,
    required this.cashJobs,
    required this.rejectJobs,
  });

  final String month;
  final int totalJobs;
  final double totalAmount;
  final double pendingAmount;
  final double cashAmount;
  final double rejectAmount;
  final int pendingJobs;
  final int cashJobs;
  final int rejectJobs;

  static CustomerMonthReport empty(String month) => CustomerMonthReport(
        month: month,
        totalJobs: 0,
        totalAmount: 0,
        pendingAmount: 0,
        cashAmount: 0,
        rejectAmount: 0,
        pendingJobs: 0,
        cashJobs: 0,
        rejectJobs: 0,
      );

  /// Sums several months' server totals (used for lifetime figures).
  static CustomerMonthReport sum(String label, Iterable<CustomerMonthReport> rows) {
    var r = empty(label);
    for (final m in rows) {
      r = CustomerMonthReport(
        month: label,
        totalJobs: r.totalJobs + m.totalJobs,
        totalAmount: r.totalAmount + m.totalAmount,
        pendingAmount: r.pendingAmount + m.pendingAmount,
        cashAmount: r.cashAmount + m.cashAmount,
        rejectAmount: r.rejectAmount + m.rejectAmount,
        pendingJobs: r.pendingJobs + m.pendingJobs,
        cashJobs: r.cashJobs + m.cashJobs,
        rejectJobs: r.rejectJobs + m.rejectJobs,
      );
    }
    return r;
  }

  /// Builds per-month totals from jobs, the same way the server does
  /// (month of `created_at`; totals include every status).
  static List<CustomerMonthReport> fromJobs(Iterable<Job> jobs) {
    final byMonth = <String, CustomerMonthReport>{};
    for (final j in jobs) {
      final d = j.createdAt;
      if (d == null) continue;
      final key = '${d.year}-${d.month.toString().padLeft(2, '0')}';
      final r = byMonth[key] ?? empty(key);
      final s = j.status;
      byMonth[key] = CustomerMonthReport(
        month: key,
        totalJobs: r.totalJobs + 1,
        totalAmount: r.totalAmount + j.amount,
        pendingAmount: r.pendingAmount + (s == JobStatus.pending ? j.amount : 0),
        cashAmount: r.cashAmount + (s == JobStatus.cash ? j.amount : 0),
        rejectAmount: r.rejectAmount + (s == JobStatus.reject ? j.amount : 0),
        pendingJobs: r.pendingJobs + (s == JobStatus.pending ? 1 : 0),
        cashJobs: r.cashJobs + (s == JobStatus.cash ? 1 : 0),
        rejectJobs: r.rejectJobs + (s == JobStatus.reject ? 1 : 0),
      );
    }
    return byMonth.values.toList()..sort((a, b) => b.month.compareTo(a.month));
  }

  factory CustomerMonthReport.fromJson(Map<String, dynamic> json) => CustomerMonthReport(
        month: asString(json['month']),
        totalJobs: asInt(json['total_jobs']),
        totalAmount: asDouble(json['total_amount']),
        pendingAmount: asDouble(json['pending_amount']),
        cashAmount: asDouble(json['cash_amount']),
        rejectAmount: asDouble(json['reject_amount']),
        pendingJobs: asInt(json['pending_jobs']),
        cashJobs: asInt(json['cash_jobs']),
        rejectJobs: asInt(json['reject_jobs']),
      );
}

/// `customers/get_one.php` response `data`.
class CustomerDetails {
  const CustomerDetails({
    required this.customer,
    required this.selectedMonth,
    required this.monthlyReport,
    required this.jobs,
  });

  final Customer customer;
  final String? selectedMonth;
  final List<CustomerMonthReport> monthlyReport;
  final List<Job> jobs;

  factory CustomerDetails.fromJson(Map<String, dynamic> json) => CustomerDetails(
        customer: Customer.fromJson(asMap(json['customer'])),
        selectedMonth: asStringOrNull(json['selected_month']),
        monthlyReport: asMapList(json['monthly_report']).map(CustomerMonthReport.fromJson).toList(),
        jobs: asMapList(json['jobs']).map(Job.fromJson).toList(),
      );
}
