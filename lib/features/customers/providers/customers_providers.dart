import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/validators.dart';
import '../../../data/models/customer.dart';

enum CustomerFilter {
  all('All'),
  withPending('With pending'),
  noPending('No pending');

  const CustomerFilter(this.label);
  final String label;
}

class CustomersListState {
  const CustomersListState({
    this.search = '',
    this.filter = CustomerFilter.all,
    this.pagedItems = const [],
    this.page = 0,
    this.totalPages = 0,
    this.total = 0,
    this.allCustomers,
    this.isLoading = true,
    this.isLoadingMore = false,
    this.error,
    this.loadMoreError,
    this.fetchedAt,
  });

  final String search;
  final CustomerFilter filter;

  /// Server pages loaded so far (browse mode).
  final List<Customer> pagedItems;
  final int page;
  final int totalPages;
  final int total;

  /// Every customer (loaded on demand for search/filter, which the API lacks).
  final List<Customer>? allCustomers;

  final bool isLoading;
  final bool isLoadingMore;
  final Object? error;
  final Object? loadMoreError;
  final DateTime? fetchedAt;

  bool get isLocalMode => search.isNotEmpty || filter != CustomerFilter.all;

  bool get hasMore => !isLocalMode && page < totalPages;

  List<Customer> get visible {
    if (!isLocalMode) return pagedItems;
    final source = allCustomers ?? const <Customer>[];
    final q = search.toLowerCase();
    final qDigits = Validators.localDigits(search);
    return source.where((c) {
      final pending = c.pendingAmount ?? 0;
      final passesFilter = switch (filter) {
        CustomerFilter.all => true,
        CustomerFilter.withPending => pending > 0,
        CustomerFilter.noPending => pending <= 0,
      };
      if (!passesFilter) return false;
      if (q.isEmpty) return true;
      if (c.name.toLowerCase().contains(q)) return true;
      if (qDigits.isNotEmpty && c.phone.replaceAll(RegExp(r'\D'), '').contains(qDigits)) {
        return true;
      }
      return false;
    }).toList();
  }

  CustomersListState copyWith({
    String? search,
    CustomerFilter? filter,
    List<Customer>? pagedItems,
    int? page,
    int? totalPages,
    int? total,
    List<Customer>? allCustomers,
    bool clearAll = false,
    bool? isLoading,
    bool? isLoadingMore,
    Object? error,
    bool clearError = false,
    Object? loadMoreError,
    bool clearLoadMoreError = false,
    DateTime? fetchedAt,
  }) {
    return CustomersListState(
      search: search ?? this.search,
      filter: filter ?? this.filter,
      pagedItems: pagedItems ?? this.pagedItems,
      page: page ?? this.page,
      totalPages: totalPages ?? this.totalPages,
      total: total ?? this.total,
      allCustomers: clearAll ? null : (allCustomers ?? this.allCustomers),
      isLoading: isLoading ?? this.isLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: clearError ? null : (error ?? this.error),
      loadMoreError: clearLoadMoreError ? null : (loadMoreError ?? this.loadMoreError),
      fetchedAt: fetchedAt ?? this.fetchedAt,
    );
  }
}

final customersListProvider =
    NotifierProvider<CustomersListController, CustomersListState>(CustomersListController.new);

class CustomersListController extends Notifier<CustomersListState> {
  int _request = 0;

  @override
  CustomersListState build() {
    Future.microtask(refresh);
    return const CustomersListState();
  }

  /// Reloads page 1, and the full list too if search/filter is active.
  Future<void> refresh() async {
    state = state.copyWith(clearAll: true);
    await _loadPage(1, replace: true);
    if (state.isLocalMode) await _ensureAll();
  }

  Future<void> loadMore() async {
    if (state.isLoading || state.isLoadingMore || !state.hasMore) return;
    await _loadPage(state.page + 1, replace: false);
  }

  void setSearch(String value) {
    final s = value.trim();
    if (s == state.search) return;
    state = state.copyWith(search: s);
    if (state.isLocalMode) _ensureAll();
  }

  void setFilter(CustomerFilter filter) {
    if (filter == state.filter) return;
    state = state.copyWith(filter: filter);
    if (state.isLocalMode) _ensureAll();
  }

  Future<void> _loadPage(int page, {required bool replace}) async {
    final request = ++_request;
    state = replace
        ? state.copyWith(isLoading: true, clearError: true, clearLoadMoreError: true)
        : state.copyWith(isLoadingMore: true, clearLoadMoreError: true);
    try {
      final result = await ref
          .read(customerRepositoryProvider)
          .list(page: page, limit: ApiConstants.pageSize);
      if (request != _request || !ref.mounted) return;
      state = state.copyWith(
        pagedItems: replace ? result.items : [...state.pagedItems, ...result.items],
        page: result.pagination.page,
        totalPages: result.pagination.totalPages,
        total: result.pagination.total,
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

  Future<void> _ensureAll() async {
    if (state.allCustomers != null) return;
    final request = ++_request;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final all = await ref.read(customerRepositoryProvider).fetchAll();
      if (request != _request || !ref.mounted) return;
      state = state.copyWith(
        allCustomers: all,
        total: all.length,
        isLoading: false,
        fetchedAt: DateTime.now(),
      );
    } catch (e) {
      if (request != _request || !ref.mounted) return;
      state = state.copyWith(isLoading: false, error: e);
    }
  }
}

/// Customer overview: no month → `monthly_report` covers every month, which
/// gives lifetime totals and the months for the selector.
final customerOverviewProvider =
    FutureProvider.autoDispose.family<CustomerDetails, int>((ref, id) {
  return ref.watch(customerRepositoryProvider).getOne(id);
});

/// One month's totals, taken from the overview (which has every job, see
/// [CustomerRepository.getOne]) so it agrees with the lifetime card and the
/// job history.
final customerMonthProvider = FutureProvider.autoDispose
    .family<CustomerMonthReport, ({int id, String month})>((ref, key) async {
  final details = await ref.watch(customerOverviewProvider(key.id).future);
  return details.monthlyReport.firstWhere(
    (m) => m.month == key.month,
    orElse: () => CustomerMonthReport.empty(key.month),
  );
});
