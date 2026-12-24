import '../../core/constants/api_constants.dart';
import '../../core/utils/validators.dart';
import '../models/customer.dart';
import '../models/job.dart';
import '../models/paged.dart';
import '../services/customer_service.dart';
import '../services/job_service.dart';

class CustomerRepository {
  CustomerRepository(this._service, this._jobs);

  final CustomerService _service;
  final JobService _jobs;

  Future<Paged<Customer>> list({required int page, required int limit}) =>
      _service.list(page: page, limit: limit);

  /// Every customer, fetched page by page at the server's maximum page size.
  /// Used for search and filtering because the API cannot search customers.
  Future<List<Customer>> fetchAll() async {
    final first = await _service.list(page: 1, limit: ApiConstants.maxPageSize);
    final all = [...first.items];
    final pages = first.pagination.totalPages;
    if (pages > 1) {
      final rest = await Future.wait([
        for (var p = 2; p <= pages; p++) _service.list(page: p, limit: ApiConstants.maxPageSize),
      ]);
      for (final page in rest) {
        all.addAll(page.items);
      }
    }
    return all;
  }

  /// Customer details with the full job history.
  ///
  /// `get_one.php` only returns jobs whose owner name matches the customer's
  /// name exactly, while `customers/get.php` counts every job with the
  /// customer's phone. A job saved under a different spelling (e.g. "bhuro
  /// maruti" for "bhura bhai") was counted in the list's pending amount but
  /// missing here. So jobs are also fetched by phone and merged in, and the
  /// monthly report is rebuilt from the merged jobs when any were added.
  Future<CustomerDetails> getOne(int id) async {
    final details = await _service.getOne(id);
    final phone = Validators.localDigits(details.customer.phone);
    if (phone.length < 10) return details;

    final List<Job> byPhone;
    try {
      byPhone = await _jobsByPhone(phone);
    } catch (_) {
      return details; // Best effort: keep what get_one returned.
    }

    final known = {for (final j in details.jobs) j.id};
    final extra = byPhone.where((j) => !known.contains(j.id)).toList();
    if (extra.isEmpty) return details;

    final jobs = [...details.jobs, ...extra];
    return CustomerDetails(
      customer: details.customer,
      selectedMonth: details.selectedMonth,
      monthlyReport: CustomerMonthReport.fromJobs(jobs),
      jobs: jobs,
    );
  }

  /// Every job whose owner phone is [phone] (10 local digits), in any format.
  Future<List<Job>> _jobsByPhone(String phone) async {
    Future<JobsPage> page(int p) =>
        _jobs.list(page: p, limit: ApiConstants.maxPageSize, search: phone);
    final first = await page(1);
    final all = [...first.items];
    final pages = first.pagination.totalPages;
    if (pages > 1) {
      final rest = await Future.wait([for (var p = 2; p <= pages; p++) page(p)]);
      for (final r in rest) {
        all.addAll(r.items);
      }
    }
    // Search also matches job numbers and car names; keep exact phone matches.
    return all.where((j) => Validators.localDigits(j.ownerPhone) == phone).toList();
  }

  Future<void> add(CustomerInput input) => _service.add(input);

  Future<void> update(int id, CustomerInput input) => _service.edit(id, input);

  Future<void> delete(int id) => _service.delete(id);
}
