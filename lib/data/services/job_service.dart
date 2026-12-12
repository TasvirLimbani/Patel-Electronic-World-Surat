import '../../core/constants/api_constants.dart';
import '../../core/network/api_client.dart';
import '../../core/utils/json_utils.dart';
import '../models/job.dart';
import '../models/paged.dart';

class JobsPage extends Paged<Job> {
  const JobsPage({required super.items, required super.pagination, required this.statusCounts});

  final StatusCounts statusCounts;
}

/// Endpoints 1–6: jobs.
class JobService {
  JobService(this._api);

  final ApiClient _api;

  /// GET get.php — `status` and `search` are accepted by the server
  /// (search matches job number, customer name, phone and car name).
  Future<JobsPage> list({
    int page = 1,
    int limit = ApiConstants.pageSize,
    String? status,
    String? search,
  }) async {
    final data = asMap(await _api.get(ApiConstants.jobs, query: {
      'page': page,
      'limit': limit,
      'status': status,
      'search': search,
    }));
    return JobsPage(
      items: asMapList(data['items']).map(Job.fromJson).toList(),
      pagination: Pagination.fromJson(asMap(data['pagination'])),
      statusCounts: StatusCounts.fromJson(asMap(data['status_counts'])),
    );
  }

  /// GET get_one.php?id=
  Future<Job> getOne(int id) async {
    final data = await _api.get(ApiConstants.jobOne, query: {'id': id});
    return Job.fromJson(asMap(data));
  }

  /// GET check_jobnumber.php?jobnumber= → true when the number is free.
  Future<bool> isJobNumberAvailable(String jobNumber) async {
    final data = asMap(await _api.get(ApiConstants.checkJobNumber, query: {'jobnumber': jobNumber}));
    return data['available'] == true;
  }

  /// POST add.php — the server also creates/updates the customer by phone.
  /// The server does not stamp new rows itself (created_at was saved as NULL),
  /// so the add request carries the device's current local time.
  Future<dynamic> add(JobInput input) => _api.post(
        ApiConstants.addJob,
        {...input.toJson(), 'created_at': _sqlDateTime(DateTime.now())},
      );

  /// `YYYY-MM-DD HH:MM:SS`, the format the API returns for `created_at`.
  static String _sqlDateTime(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year}-${two(d.month)}-${two(d.day)} '
        '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
  }

  /// PUT edit.php — partial update: `{id, ...changed fields}`.
  Future<dynamic> edit(int id, Map<String, dynamic> changes) =>
      _api.put(ApiConstants.editJob, {'id': id, ...changes});

  /// DELETE delete.php
  Future<dynamic> delete(int id) => _api.delete(ApiConstants.deleteJob, {'id': id});
}
