import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/utils/debouncer.dart';
import '../../../shared/animations/entrance.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/search_field.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../providers/customers_providers.dart';
import '../widgets/customer_card.dart';

/// Screen 8.
class CustomersScreen extends ConsumerStatefulWidget {
  const CustomersScreen({super.key});

  @override
  ConsumerState<CustomersScreen> createState() => _CustomersScreenState();
}

class _CustomersScreenState extends ConsumerState<CustomersScreen> {
  final _debounce = Debouncer(const Duration(milliseconds: 250));
  final _scroll = ScrollController();
  bool _searchOpen = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400) {
        ref.read(customersListProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(customersListProvider);
    final notifier = ref.read(customersListProvider.notifier);
    final desktop = Breakpoints.isDesktop(context);
    final searchVisible = desktop || _searchOpen || state.search.isNotEmpty;
    final visible = state.visible;

    final search = SearchField(
      hint: 'Search by name or phone',
      initialValue: state.search,
      autofocus: _searchOpen && !desktop,
      onChanged: (v) => _debounce(() => notifier.setSearch(v)),
    );
    final filters = Wrap(
      spacing: 8,
      children: [
        for (final f in CustomerFilter.values)
          ChoiceChip(
            label: Text(f.label),
            labelStyle: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: state.filter == f ? Colors.white : AppColors.textPrimary,
            ),
            selectedColor: Theme.of(context).colorScheme.primary,
            backgroundColor: AppColors.white,
            showCheckmark: false,
            side: BorderSide(
              color: state.filter == f ? Colors.transparent : AppColors.border,
            ),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            selected: state.filter == f,
            onSelected: (_) => notifier.setFilter(f),
          ),
      ],
    );

    final subtitle = state.isLoading && visible.isEmpty
        ? 'Loading…'
        : state.isLocalMode
            ? '${visible.length} of ${state.allCustomers?.length ?? state.total} customers'
            : '${state.total} customers';

    final header = TabHeader(
      title: 'Customers',
      subtitle: subtitle,
      actions: [
        if (!desktop)
          IconButton(
            tooltip: searchVisible ? 'Close search' : 'Search',
            icon: Icon(searchVisible ? Icons.search_off_rounded : Icons.search_rounded),
            onPressed: () {
              if (searchVisible) {
                setState(() => _searchOpen = false);
                notifier.setSearch('');
              } else {
                setState(() => _searchOpen = true);
              }
            },
          ),
        IconButton(
          tooltip: 'Refresh',
          icon: const Icon(Icons.refresh_rounded),
          onPressed: state.isLoading ? null : notifier.refresh,
        ),
        if (desktop) ...[
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: () => context.push('/customers/new'),
            icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
            label: const Text('Add Customer'),
            style: FilledButton.styleFrom(minimumSize: const Size(150, 44)),
          ),
        ],
      ],
      bottom: desktop
          ? Row(children: [SizedBox(width: 380, child: search), const SizedBox(width: 16), filters])
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  child: searchVisible
                      ? Padding(padding: const EdgeInsets.only(bottom: 10), child: search)
                      : const SizedBox(width: double.infinity),
                ),
                filters,
              ],
            ),
    );

    Widget body;
    if (state.isLoading && visible.isEmpty) {
      body = const SkeletonList.customers();
    } else if (state.error != null && visible.isEmpty) {
      body = ErrorState(error: state.error!, onRetry: notifier.refresh);
    } else if (visible.isEmpty) {
      body = EmptyState(
        icon: Icons.people_outline_rounded,
        title: state.isLocalMode ? 'No matching customers' : 'No customers yet',
        message: state.isLocalMode ? 'Try another name or number.' : 'Tap + to add a customer.',
      );
    } else {
      final padding = desktop
          ? const EdgeInsets.fromLTRB(32, 12, 32, 110)
          : const EdgeInsets.fromLTRB(16, 12, 16, 110);
      final itemCount = visible.length + 1;
      Widget item(int i) {
        if (i == visible.length) return _Footer(state: state);
        final c = visible[i];
        return CustomerCard(customer: c, onTap: () => context.push('/customers/${c.id}'))
            .entrance(index: i % ApiConstants.pageSize);
      }

      body = RefreshIndicator(
        onRefresh: notifier.refresh,
        child: desktop
            ? CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverPadding(
                    padding: padding,
                    sliver: SliverGrid.builder(
                      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                        maxCrossAxisExtent: 440,
                        mainAxisExtent: 96,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                      ),
                      itemCount: visible.length,
                      itemBuilder: (_, i) => item(i),
                    ),
                  ),
                  SliverToBoxAdapter(child: _Footer(state: state)),
                  const SliverToBoxAdapter(child: SizedBox(height: 110)),
                ],
              )
            : ListView.separated(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                padding: padding,
                itemCount: itemCount,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => item(i),
              ),
      );
      // Same Column shape with or without the error, so the list below
      // keeps its state (no rebuild + re-animation).
      body = Column(children: [
        if (state.error != null)
          Padding(
            key: const ValueKey('error'),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: ErrorState(error: state.error!, compact: true, onRetry: notifier.refresh),
          ),
        Expanded(key: const ValueKey('list'), child: body),
      ]);
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          header,
          RefreshBar(active: state.isLoading && visible.isNotEmpty),
          Expanded(child: body),
        ],
      ),
    );
  }
}

class _Footer extends ConsumerWidget {
  const _Footer({required this.state});

  final CustomersListState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.loadMoreError != null) {
      return ErrorState(
        error: state.loadMoreError!,
        compact: true,
        onRetry: ref.read(customersListProvider.notifier).loadMore,
      );
    }
    if (state.isLoadingMore || state.hasMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4)),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: Column(
          children: [
            UpdatedLabel(at: state.fetchedAt),
            if (state.isLocalMode)
              Text('Search and filters run on all customers loaded from the server.',
                  style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ),
    );
  }
}
