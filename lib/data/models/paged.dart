import '../../core/utils/json_utils.dart';

/// `data.pagination` as returned by the list endpoints.
class Pagination {
  const Pagination({
    required this.page,
    required this.limit,
    required this.total,
    required this.totalPages,
  });

  final int page;
  final int limit;
  final int total;
  final int totalPages;

  bool get hasMore => page < totalPages;

  factory Pagination.fromJson(Map<String, dynamic> json) => Pagination(
        page: asInt(json['page']),
        limit: asInt(json['limit']),
        total: asInt(json['total']),
        totalPages: asInt(json['total_pages']),
      );
}

class Paged<T> {
  const Paged({required this.items, required this.pagination});

  final List<T> items;
  final Pagination pagination;
}

/// `data.status_counts` from `get.php` — counts across all jobs.
class StatusCounts {
  const StatusCounts({required this.pending, required this.cash, required this.reject});

  final int pending;
  final int cash;
  final int reject;

  int get all => pending + cash + reject;

  factory StatusCounts.fromJson(Map<String, dynamic> json) => StatusCounts(
        pending: asInt(json['pending']),
        cash: asInt(json['cash']),
        reject: asInt(json['reject']),
      );
}
