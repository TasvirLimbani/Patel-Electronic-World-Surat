import '../../core/constants/api_constants.dart';
import '../../core/utils/validators.dart';
import '../models/job.dart';
import '../services/job_service.dart';

class JobRepository {
  JobRepository(this._service);

  final JobService _service;

  Future<JobsPage> list({required int page, required int limit, JobStatus? status, String? search}) =>
      _service.list(page: page, limit: limit, status: status?.apiValue, search: search?.trim());

  Future<Job> getOne(int id) => _service.getOne(id);

  /// Every pending job of the customer with this phone number, oldest first.
  /// The server's search also matches names and car names, so results are
  /// re-checked against the phone digits.
  Future<List<Job>> pendingForPhone(String phone) async {
    final digits = Validators.localDigits(phone);
    if (digits.isEmpty) return const [];
    final jobs = <Job>[];
    var page = 1;
    while (true) {
      final result = await _service.list(
        page: page,
        limit: ApiConstants.maxPageSize,
        status: JobStatus.pending.apiValue,
        search: digits,
      );
      jobs.addAll(result.items.where(
        (j) => j.status == JobStatus.pending && Validators.localDigits(j.ownerPhone) == digits,
      ));
      if (page >= result.pagination.totalPages || result.items.isEmpty) break;
      page++;
    }
    jobs.sort((a, b) {
      final ad = a.createdAt, bd = b.createdAt;
      if (ad == null || bd == null) return a.id.compareTo(b.id);
      return ad.compareTo(bd);
    });
    return jobs;
  }

  Future<bool> isJobNumberAvailable(String jobNumber) =>
      _service.isJobNumberAvailable(jobNumber.trim());

  Future<void> add(JobInput input) => _service.add(input);

  /// Sends only changed fields. Returns false when there was nothing to save.
  Future<bool> update(Job original, JobInput input) async {
    final changes = input.changesFrom(original);
    if (changes.isEmpty) return false;
    await _service.edit(original.id, changes);
    return true;
  }

  Future<void> delete(int id) => _service.delete(id);
}
