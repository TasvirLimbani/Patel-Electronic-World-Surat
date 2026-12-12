import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/customer.dart';
import '../../../data/models/job.dart';
import '../../../data/models/paged.dart';

class JobsListState {
  const JobsListState({
    this.status,
    this.search = '',
    this.items = const [],
    this.page = 0,
    this.totalPages = 0,
    this.total = 0,
    this.statusCounts,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.error,
    this.loadMoreError,
    this.fetchedAt,
  });

  final JobStatus? status;
  final String search;
  final List<Job> items;
  final int page;
  final int totalPages;
  final int total;
  final StatusCounts? statusCounts;
  final bool isLoading;
  final bool isLoadingMore;
  final Object? error;
  final Object? loadMoreError;
  final DateTime? fetchedAt;

  bool get hasMore => page < totalPages;

  JobsListState copyWith({
    JobStatus? status,
    bool clearStatus = false,
    String? search,
    List<Job>? items,
    int? page,
    int? totalPages,
    int? total,
    StatusCounts? statusCounts,
    bool? isLoading,
    bool? isLoadingMore,
    Object? error,
    bool clearError = false,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
    DateTime? fetchedAt,
  }) {
    return JobsListState(
      status: clearStatus ? null : (status ?? this.status),
      search: search ?? this.search,
      items: items ?? this.items,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      total: total ?? this.total,
      statusCounts: statusCounts ?? this.statusCounts,
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      loadMoreError: clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }
}

/// Server-side paginated, filtered and searched jobs list.
/// Mobile appends pages ([loadMore]); the desktop table jumps ([goToPage]).
final jobsListProvider = NotifierProvider<JobsListController, JobsListState>(JobsListController.new);

class JobsListController extends Notifier<JobsListState> {
  int _request = 0;

  @override
  JobsListState build() {
    Future.microtask(() => _load(page: 1, replace: true));
    return const JobsListState();
  }

  Future<void> refresh() => _load(page: 1, replace: true);

  void setStatus(JobStatus? status) {
    if (status == state.status) return;
    state = state.copyWith(status: status, clearStatus: status == null, items: const []);
    _load(page: 1, replace: true);
  }

  void setSearch(String search) {
    final s = search.trim();
    if (s == state.search) return;
    state = state.copyWith(search: s, items: const []);
    _load(page: 1, replace: true);
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    await _load(page: state.page + 1, replace: false);
  }

  Future<void> goToPage(int page) => _load(page: page, replace: true);

  Future<void> _load({required int page, required bool replace}) async {
    final request = ++_request;
    state = replace
        ? state.copyWith(isLoading: true, clearError: true, clearLoadMoreError: true)
        : state.copyWith(isLoadingMore: true, clearLoadMoreError: true);
    try {
      final result = await ref.read(jobRepositoryProvider).list(
            page: page,
            limit: ApiConstants.pageSize,
            status: state.status,
            search: state.search,
          );
      if (request != _request || !ref.mounted) return;
      state = state.copyWith(
        items: replace ? result.items : [...state.items, ...result.items],
        page: result.pagination.page,
        totalPages: result.pagination.totalPages,
        total: result.pagination.total,
        statusCounts: result.statusCounts,
        isLoading: false,
        isLoadingMore: false,
        fetchedAt: DateTime.now(),
      );
    } catch (e) {
      if (request != _request || !ref.mounted) return;
      state = replace
          ? state.copyWith(isLoading: false, error: e)
          : state.copyWith(isLoadingMore: false, loadMoreError: e);
    }
  }
}

/// One job, fresh from `get_one.php`.
final jobDetailProvider = FutureProvider.autoDispose.family<Job, int>((ref, id) {
  return ref.watch(jobRepositoryProvider).getOne(id);
});

class JobFormSuggestions {
  const JobFormSuggestions({
    required this.carNames,
    required this.categories,
    required this.amounts,
    required this.customers,
  });

  /// Most used first.
  final List<String> carNames;
  final List<String> categories;
  final List<double> amounts;
  final List<Customer> customers;

  static const empty =
      JobFormSuggestions(carNames: [], categories: [], amounts: [], customers: []);
}

/// Suggestions for the job form, built from real data: the latest 100 jobs
/// (car names, categories, amounts) and every customer (name + phone).
/// The API has no dedicated suggestion endpoints.
final jobFormSuggestionsProvider = FutureProvider<JobFormSuggestions>((ref) async {
  final jobsFuture = ref.watch(jobRepositoryProvider).list(page: 1, limit: ApiConstants.maxPageSize);
  final customersFuture = ref.watch(customerRepositoryProvider).fetchAll();
  final jobs = (await jobsFuture).items;

  List<T> byFrequency<T>(Iterable<T> values) {
    final counts = <T, int>{};
    for (final v in values) {
      counts[v] = (counts[v] ?? 0) + 1;
    }
    return counts.keys.toList()..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  }

  // Car names are stored in mixed case; group them case-insensitively.
  final carNames = <String, String>{};
  for (final j in jobs) {
    final c = j.carName.trim();
    if (c.isNotEmpty) carNames.putIfAbsent(c.toLowerCase(), () => c);
  }
  final carOrder = byFrequency(jobs.map((j) => j.carName.trim().toLowerCase()).where((c) => c.isNotEmpty));

  List<Customer> customers;
  try {
    // The server holds some customers twice (phone saved with and without
    // +91); suggest each person once, preferring the +91 record.
    final byPhone = <String, Customer>{};
    for (final c in await customersFuture) {
      final digits = Validators.localDigits(c.phone);
      final key = digits.isEmpty ? 'id:${c.id}' : digits;
      final existing = byPhone[key];
      if (existing == null || (!existing.phone.startsWith('+') && c.phone.startsWith('+'))) {
        byPhone[key] = c;
      }
    }
    customers = byPhone.values.toList();
  } catch (_) {
    customers = const []; // Other suggestions still work.
  }

  return JobFormSuggestions(
    carNames: [for (final k in carOrder) carNames[k]!],
    categories: byFrequency(jobs.map((j) => j.category.trim()).where((c) => c.isNotEmpty)),
    amounts: byFrequency(jobs.map((j) => j.amount).where((a) => a > 0)),
    customers: customers,
  );
});
