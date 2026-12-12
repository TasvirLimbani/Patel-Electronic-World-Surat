import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/providers/refresh.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/customer.dart';
import '../../../data/models/job.dart';
import '../../../shared/animations/entrance.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/avatar.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/contact_buttons.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/stat_card.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/widgets/sub_page_scaffold.dart';
import '../../jobs/widgets/invoice_button.dart';
import '../providers/customers_providers.dart';

/// Screen 9. Lifetime totals come from the server's per-month report
/// (`get_one.php` without month); the month card uses `month=YYYY-MM`.
class CustomerDetailsScreen extends ConsumerStatefulWidget {
  const CustomerDetailsScreen({super.key, required this.customerId});

  final int customerId;

  @override
  ConsumerState<CustomerDetailsScreen> createState() => _CustomerDetailsScreenState();
}

class _CustomerDetailsScreenState extends ConsumerState<CustomerDetailsScreen> {
  static const _pageSize = 20;

  String? _month;
  bool _onlySelectedMonth = true;
  bool _deleting = false;

  /// How many history rows are built; grows by [_pageSize] as the user
  /// scrolls near the end, so long histories don't build every row at once.
  int _visible = _pageSize;
  final _scroll = ScrollController();

  // Sorted jobs, recomputed only when the loaded details change.
  CustomerDetails? _sortedFor;
  List<Job> _sorted = const [];

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _onScroll() {
    final p = _scroll.position;
    if (p.pixels > p.maxScrollExtent - 600) _showMore();
  }

  int _shownTotal = 0;

  void _showMore() {
    if (_visible >= _shownTotal) return;
    setState(() => _visible += _pageSize);
  }

  void _setMonth(String m) => setState(() {
        _month = m;
        _visible = _pageSize;
      });

  Future<void> _delete(Customer c) async {
    final ok = await showConfirmDialog(
      context,
      title: 'Delete customer?',
      message: '${Fmt.titleCase(c.name)} will be permanently deleted. '
          'How the server treats their existing jobs is decided by the API.',
    );
    if (!ok || !mounted) return;
    setState(() => _deleting = true);
    try {
      await ref.read(customerRepositoryProvider).delete(c.id);
      if (!mounted) return;
      refreshBusinessData(ref);
      showAppSnack(context, 'Customer deleted');
      context.canPop() ? context.pop() : context.go('/customers');
    } catch (e) {
      if (!mounted) return;
      setState(() => _deleting = false);
      showAppSnack(context, ApiException.describe(e), error: true);
    }
  }

  Future<void> _refresh() async {
    ref.invalidate(customerOverviewProvider(widget.customerId));
    ref.invalidate(customerMonthProvider);
    try {
      await ref.read(customerOverviewProvider(widget.customerId).future);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(customerOverviewProvider(widget.customerId));
    final details = async.value;

    return SubPageScaffold(
      title: 'Customer Details',
      navIndex: 2,
      fallbackPath: '/customers',
      maxWidth: 760,
      actions: details == null
          ? null
          : [
              IconButton(
                tooltip: 'Edit customer',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => context.push('/customers/${widget.customerId}/edit'),
              ),
              IconButton(
                tooltip: 'Delete customer',
                onPressed: _deleting ? null : () => _delete(details.customer),
                icon: _deleting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.delete_outline_rounded, color: AppColors.reject),
              ),
            ],
      body: details == null
          ? (async.hasError
              ? ErrorState(error: async.error!, onRetry: _refresh)
              : const CustomerDetailsSkeleton())
          : Column(children: [
              RefreshBar(active: async.isLoading),
              Expanded(child: _buildBody(details)),
            ]),
    );
  }

  Widget _buildBody(CustomerDetails d) {
    final reports = [...d.monthlyReport]..sort((a, b) => b.month.compareTo(a.month));
    final lifetime = CustomerMonthReport.sum('all', reports);
    final current = Fmt.monthKey(DateTime.now());
    final selected = _month ?? (reports.isNotEmpty ? reports.first.month : current);

    if (!identical(_sortedFor, d)) {
      _sortedFor = d;
      _sorted = [...d.jobs]
        ..sort((a, b) => (b.createdAt ?? DateTime(0)).compareTo(a.createdAt ?? DateTime(0)));
    }
    final jobs = _sorted;
    final shownJobs = _onlySelectedMonth
        ? jobs.where((j) => j.createdAt != null && Fmt.monthKey(j.createdAt!) == selected).toList()
        : jobs;
    _shownTotal = shownJobs.length;
    final visible = _visible.clamp(0, shownJobs.length);

    final sections = <Widget>[
      _ProfileCard(customer: d.customer),
      _LifetimeCard(totals: lifetime),
      _MonthCard(
        customerId: widget.customerId,
        month: selected,
        maxMonth: current,
        onMonth: _setMonth,
      ),
    ];

    const pad = 16.0;
    final cardDecoration = BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.border.withValues(alpha: 0.7)),
      boxShadow: AppColors.softShadow,
    );

    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: _scroll,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(pad, pad, pad, 0),
            sliver: SliverList.list(children: [
              for (var i = 0; i < sections.length; i++) ...[
                sections[i].entrance(key: ValueKey('section$i'), index: i),
                const SizedBox(height: 14),
              ],
            ]),
          ),
          // Job history: one card, rows built lazily as they scroll in.
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(pad, 0, pad, 40),
            sliver: DecoratedSliver(
              decoration: cardDecoration,
              sliver: SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverMainAxisGroup(slivers: [
                  SliverToBoxAdapter(
                    child: _HistoryHeader(
                      shown: shownJobs.length,
                      totalCount: jobs.length,
                      onlySelectedMonth: _onlySelectedMonth,
                      monthLabel: Fmt.monthKeyLong(selected),
                      onToggle: (v) => setState(() {
                        _onlySelectedMonth = v;
                        _visible = _pageSize;
                      }),
                    ),
                  ),
                  if (shownJobs.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: Text(
                            _onlySelectedMonth
                                ? 'No jobs in ${Fmt.monthKeyLong(selected)}'
                                : 'No jobs',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ),
                    )
                  else
                    SliverList.builder(
                      itemCount: visible,
                      itemBuilder: (_, i) => _HistoryRow(job: shownJobs[i]),
                    ),
                  if (visible < shownJobs.length)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Center(
                          child: TextButton(
                            onPressed: _showMore,
                            child: Text('Showing $visible of ${shownJobs.length} · Load more'),
                          ),
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.customer});

  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    Widget info(IconData icon, String? value, String empty) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 16, color: AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  value == null || value.isEmpty ? empty : value,
                  style: value == null || value.isEmpty ? t.bodySmall : t.bodyMedium,
                ),
              ),
            ],
          ),
        );
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              InitialsAvatar(name: customer.name, seed: customer.id, size: 54),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.titleCase(customer.name), style: t.titleMedium?.copyWith(fontSize: 18)),
                    const SizedBox(height: 2),
                    Text(Fmt.phone(customer.phone), style: t.bodySmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          info(Icons.location_on_outlined, customer.address, 'No address'),
          info(Icons.sticky_note_2_outlined, customer.notes, 'No notes'),
          const SizedBox(height: 14),
          ContactActionRow(phone: customer.phone),
          const SizedBox(height: 12),
          InvoiceButton(customerName: customer.name, phone: customer.phone),
        ],
      ),
    );
  }
}

class _LifetimeCard extends StatelessWidget {
  const _LifetimeCard({required this.totals});

  final CustomerMonthReport totals;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardHeader(title: 'All-time Summary'),
          const SizedBox(height: 12),
          _StatGrid(cells: [
            MiniStat(label: 'Total Jobs', value: Fmt.count(totals.totalJobs)),
            MiniStat(label: 'Total Amount', value: Fmt.money(totals.totalAmount)),
            MiniStat(
              label: 'Cash Amount',
              value: Fmt.money(totals.cashAmount),
              valueColor: AppColors.success,
            ),
            MiniStat(
              label: 'Pending',
              value: Fmt.money(totals.pendingAmount),
              valueColor: AppColors.pending,
            ),
          ]),
        ],
      ),
    );
  }
}

class _MonthCard extends ConsumerWidget {
  const _MonthCard({
    required this.customerId,
    required this.month,
    required this.maxMonth,
    required this.onMonth,
  });

  final int customerId;
  final String month;

  /// Latest month that can be chosen (the current month).
  final String maxMonth;
  final ValueChanged<String> onMonth;

  static String _shift(String key, int delta) {
    final d = Fmt.monthKeyToDate(key) ?? DateTime.now();
    return Fmt.monthKey(DateTime(d.year, d.month + delta));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(customerMonthProvider((id: customerId, month: month)));
    final prev = _shift(month, -1);
    final next = _shift(month, 1);
    final hasNext = next.compareTo(maxMonth) <= 0;
    final options = [if (hasNext) next, month, prev];
    final dropdown = PopupMenuButton<String>(
      tooltip: 'Choose month',
      initialValue: month,
      position: PopupMenuPosition.under,
      color: AppColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      onSelected: onMonth,
      itemBuilder: (_) => [
        for (final m in options) PopupMenuItem(value: m, child: Text(Fmt.monthKeyLong(m))),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(Fmt.monthKeyLong(month),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textPrimary)),
          const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
        ]),
      ),
    );
    Widget arrow(IconData icon, String tip, String? target) => IconButton(
          tooltip: tip,
          visualDensity: VisualDensity.compact,
          iconSize: 20,
          onPressed: target == null ? null : () => onMonth(target),
          icon: Icon(icon),
        );
    final picker = Row(mainAxisSize: MainAxisSize.min, children: [
      arrow(Icons.chevron_left_rounded, 'Previous month', prev),
      dropdown,
      arrow(Icons.chevron_right_rounded, 'Next month', hasNext ? next : null),
    ]);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardHeader(title: 'Month-wise Summary', trailing: picker),
          const SizedBox(height: 12),
          async.when(
            loading: () => const SkeletonBox(height: 56),
            error: (e, _) => ErrorState(
              error: e,
              compact: true,
              onRetry: () => ref.invalidate(customerMonthProvider((id: customerId, month: month))),
            ),
            data: (r) => _StatGrid(cells: [
              MiniStat(label: 'Jobs', value: Fmt.count(r.totalJobs)),
              MiniStat(label: 'Total Amount', value: Fmt.money(r.totalAmount)),
              MiniStat(label: 'Cash', value: Fmt.money(r.cashAmount), valueColor: AppColors.success),
              MiniStat(
                label: 'Pending',
                value: Fmt.money(r.pendingAmount),
                valueColor: AppColors.pending,
              ),
            ]),
          ),
        ],
      ),
    );
  }
}

class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.cells});

  final List<Widget> cells;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      final perRow = c.maxWidth < 380 ? 2 : 4;
      final w = (c.maxWidth - 10 * (perRow - 1)) / perRow;
      return Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final cell in cells)
            Container(
              width: w,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
              ),
              child: cell,
            ),
        ],
      );
    });
  }
}

class _HistoryHeader extends StatelessWidget {
  const _HistoryHeader({
    required this.shown,
    required this.totalCount,
    required this.onlySelectedMonth,
    required this.monthLabel,
    required this.onToggle,
  });

  final int shown;
  final int totalCount;
  final bool onlySelectedMonth;
  final String monthLabel;
  final ValueChanged<bool> onToggle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: CardHeader(
        title: 'Job History',
        subtitle: onlySelectedMonth
            ? '$shown in $monthLabel'
            : '$totalCount ${totalCount == 1 ? 'job' : 'jobs'} · all months',
        trailing: FilterChip(
          label: const Text('All months'),
          labelStyle: GoogleFonts.poppins(fontSize: 11),
          visualDensity: VisualDensity.compact,
          selected: !onlySelectedMonth,
          onSelected: (all) => onToggle(!all),
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.job});

  final Job job;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final primary = Theme.of(context).colorScheme.primary;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => context.push('/jobs/${job.id}', extra: job),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 4),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.jobNumber.isEmpty ? 'No job number' : '#${job.jobNumber}',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: job.jobNumber.isEmpty ? AppColors.textSecondary : primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      Fmt.titleCase(job.carName),
                      if (job.category.isNotEmpty) '(${job.category})',
                    ].join(' '),
                    style: t.bodySmall?.copyWith(color: AppColors.textPrimary),
                  ),
                  Text(Fmt.dateTime(job.createdAt), style: t.labelSmall),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  Fmt.money(job.amount),
                  style: GoogleFonts.poppins(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 4),
                StatusBadge(statusRaw: job.statusRaw, solid: false),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
