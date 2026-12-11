import '../models/job.dart';
import '../services/job_service.dart';

class JobRepository {
  JobRepository(this._service);

  final JobService _service;

  Future<JobsPage> list({required int page, required int limit, JobStatus? status, String? search}) =>
      _service.list(page: page, limit: limit, status: status?.apiValue, search: search?.trim());

  Future<Job> getOne(int id) => _service.getOne(id);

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
