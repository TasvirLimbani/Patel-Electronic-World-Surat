import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/api_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/breakpoints.dart';
import '../../../core/utils/debouncer.dart';
import '../../../shared/animations/entrance.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_header.dart';
import '../../../shared/widgets/search_field.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../providers/jobs_providers.dart';
import '../widgets/job_card.dart';
import '../widgets/jobs_table.dart';
import '../widgets/status_filter_chips.dart';

/// Screen 4 (mobile cards, infinite scroll) and 15 (desktop table, pages).
class JobsScreen extends ConsumerStatefulWidget {
  const JobsScreen({super.key});

  @override
  ConsumerState<JobsScreen> createState() => _JobsScreenState();
}

class _JobsScreenState extends ConsumerState<JobsScreen> {
  final _debounce = Debouncer();
  final _scroll = ScrollController();
  bool _searchOpen = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.extentAfter < 400 && !Breakpoints.isDesktop(context)) {
        ref.read(jobsListProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onSearch(String v) =>
      _debounce(() => ref.read(jobsListProvider.notifier).setSearch(v));

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(jobsListProvider);
    final notifier = ref.read(jobsListProvider.notifier);
    final desktop = Breakpoints.isDesktop(context);
    final searchVisible = desktop || _searchOpen || state.search.isNotEmpty;

    final search = SearchField(
      hint: 'Search by job number, name, phone, car…',
      initialValue: state.search,
      autofocus: _searchOpen && !desktop,
      onChanged: _onSearch,
    );
    final chips = StatusFilterChips(
      selected: state.status,
      counts: state.statusCounts,
      onSelected: notifier.setStatus,
    );

    final header = TabHeader(
      title: 'Jobs',
      subtitle: state.isLoading && state.items.isEmpty
          ? 'Loading…'
          : '${state.total} ${state.status?.label.toLowerCase() ?? ''} jobs'
              '${state.search.isEmpty ? '' : ' matching “${state.search}”'}'
              .replaceAll('  ', ' '),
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
            onPressed: () => context.push('/jobs/new'),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Add Job'),
            style: FilledButton.styleFrom(minimumSize: const Size(120, 44)),
          ),
        ],
      ],
      bottom: desktop
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  child: searchVisible
                      ? Padding(padding: const EdgeInsets.only(bottom: 10), child: search)
                      : const SizedBox(width: double.infinity),
                ),
                chips,
              ],
            ),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Column(
        children: [
          header,
          Expanded(
            child: desktop
                ? _DesktopBody(state: state, search: search, chips: chips)
                : _MobileBody(state: state, scroll: _scroll),
          ),
        ],
      ),
    );
  }
}

class _MobileBody extends ConsumerWidget {
  const _MobileBody({required this.state, required this.scroll});

  final JobsListState state;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(jobsListProvider.notifier);
    if (state.isLoading && state.items.isEmpty) return const SkeletonList.jobs();
    if (state.error != null && state.items.isEmpty) {
      return ErrorState(error: state.error!, onRetry: notifier.refresh);
    }
    if (state.items.isEmpty) {
      return RefreshIndicator(
        onRefresh: notifier.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            const SizedBox(height: 40),
            EmptyState(
              icon: Icons.assignment_outlined,
              title: state.search.isNotEmpty ? 'No matching jobs' : 'No jobs found',
              message: state.search.isNotEmpty
                  ? 'Try a different job number, name, phone or car.'
                  : 'Tap + to add a job.',
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: notifier.refresh,
      child: ListView.separated(
        controller: scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        itemCount: state.items.length + 2,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) {
          if (i == 0) {
            return Row(children: [
              if (state.isLoading) const LinearProgressIndicator(minHeight: 2).expandedBox,
              if (!state.isLoading) UpdatedLabel(at: state.fetchedAt),
            ]);
          }
          if (i == state.items.length + 1) return _ListFooter(state: state);
          final job = state.items[i - 1];
          return JobCard(
            job: job,
            onTap: () => context.push('/jobs/${job.id}', extra: job),
          ).entrance(index: (i - 1) % ApiConstants.pageSize);
        },
      ),
    );
  }
}

class _ListFooter extends ConsumerWidget {
  const _ListFooter({required this.state});

  final JobsListState state;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (state.loadMoreError != null) {
      return ErrorState(
        error: state.loadMoreError!,
        compact: true,
        onRetry: ref.read(jobsListProvider.notifier).loadMore,
      );
    }
    if (state.isLoadingMore || state.hasMore) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4))),
      );
    }
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Center(
        child: Text('All ${state.total} jobs loaded', style: Theme.of(context).textTheme.labelSmall),
      ),
    );
  }
}

class _DesktopBody extends ConsumerWidget {
  const _DesktopBody({required this.state, required this.search, required this.chips});

  final JobsListState state;
  final Widget search;
  final Widget chips;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notifier = ref.read(jobsListProvider.notifier);
    const size = ApiConstants.pageSize;
    // If pages were appended (e.g. after resizing from mobile), show the current page only.
    final rows = state.items.length > size && state.page > 1
        ? state.items.sublist(((state.page - 1) * size).clamp(0, state.items.length))
        : state.items;

    Widget content;
    if (state.isLoading && state.items.isEmpty) {
      content = const SkeletonList.jobs(count: 6, padding: EdgeInsets.zero);
    } else if (state.error != null && state.items.isEmpty) {
      content = ErrorState(error: state.error!, onRetry: notifier.refresh);
    } else if (state.items.isEmpty) {
      content = EmptyState(
        icon: Icons.assignment_outlined,
        title: state.search.isNotEmpty ? 'No matching jobs' : 'No jobs found',
      );
    } else {
      content = Column(
        children: [
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ErrorState(error: state.error!, compact: true, onRetry: notifier.refresh),
            ),
          AnimatedOpacity(
            opacity: state.isLoading ? 0.5 : 1,
            duration: const Duration(milliseconds: 200),
            child: JobsTable(
              jobs: rows,
              onOpen: (j) => context.push('/jobs/${j.id}', extra: j),
              onEdit: (j) => context.push('/jobs/${j.id}/edit'),
            ),
          ),
          const SizedBox(height: 16),
          TablePager(
            page: state.page,
            totalPages: state.totalPages,
            total: state.total,
            pageSize: size,
            shown: rows.length,
            onPage: notifier.goToPage,
          ),
        ],
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(32, 8, 32, 110),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: Breakpoints.maxContentWidth),
          child: AppCard(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    SizedBox(width: 380, child: search),
                    const SizedBox(width: 16),
                    Expanded(child: chips),
                    UpdatedLabel(at: state.fetchedAt, refreshing: state.isLoading),
                  ],
                ),
                const SizedBox(height: 18),
                content,
              ],
            ),
          ).entrance(),
        ),
      ),
    );
  }
}

extension on Widget {
  Widget get expandedBox => Expanded(child: this);
}
