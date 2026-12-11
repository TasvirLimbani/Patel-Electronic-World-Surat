import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/job.dart';
import '../../../shared/widgets/status_badge.dart';

/// Desktop jobs table (screen 15).
class JobsTable extends StatelessWidget {
  const JobsTable({super.key, required this.jobs, required this.onOpen, required this.onEdit});

  final List<Job> jobs;
  final ValueChanged<Job> onOpen;
  final ValueChanged<Job> onEdit;

  static const _cols = <(String, int)>[
    ('Job No.', 12),
    ('Owner Name', 16),
    ('Car Name', 14),
    ('Category', 9),
    ('Amount', 10),
    ('Status', 9),
    ('Date & Time', 15),
    ('', 5),
  ];

  @override
  Widget build(BuildContext context) {
    final header = GoogleFonts.poppins(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      color: const Color(0xFF5B6275),
    );
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              for (final c in _cols) Expanded(flex: c.$2, child: Text(c.$1, style: header)),
            ],
          ),
        ),
        for (final job in jobs) _JobRow(job: job, onOpen: onOpen, onEdit: onEdit),
      ],
    );
  }
}

class _JobRow extends StatefulWidget {
  const _JobRow({required this.job, required this.onOpen, required this.onEdit});

  final Job job;
  final ValueChanged<Job> onOpen;
  final ValueChanged<Job> onEdit;

  @override
  State<_JobRow> createState() => _JobRowState();
}

class _JobRowState extends State<_JobRow> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final job = widget.job;
    final primary = Theme.of(context).colorScheme.primary;
    final cell = GoogleFonts.poppins(fontSize: 12.5, color: AppColors.textPrimary);
    Widget text(String s, int flex, {TextStyle? style}) => Expanded(
          flex: flex,
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis, style: style ?? cell),
          ),
        );
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => widget.onOpen(job),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: _hover ? primary.withValues(alpha: 0.04) : Colors.transparent,
            border: const Border(bottom: BorderSide(color: AppColors.divider)),
          ),
          child: Row(
            children: [
              text(
                job.jobNumber.isEmpty ? '—' : '#${job.jobNumber}',
                12,
                style: cell.copyWith(color: primary, fontWeight: FontWeight.w600),
              ),
              text(Fmt.titleCase(job.ownerName), 16),
              text(Fmt.titleCase(job.carName), 14),
              text(job.category.isEmpty ? '—' : job.category, 9),
              text(Fmt.money(job.amount), 10, style: cell.copyWith(fontWeight: FontWeight.w600)),
              Expanded(
                flex: 9,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge(statusRaw: job.statusRaw, solid: false),
                ),
              ),
              text(Fmt.dateTime(job.createdAt), 15,
                  style: cell.copyWith(color: AppColors.textSecondary)),
              Expanded(
                flex: 5,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Edit job',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => widget.onEdit(job),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Showing 1 to 20 of 1,170 entries" + page buttons.
class TablePager extends StatelessWidget {
  const TablePager({
    super.key,
    required this.page,
    required this.totalPages,
    required this.total,
    required this.pageSize,
    required this.shown,
    required this.onPage,
  });

  final int page;
  final int totalPages;
  final int total;
  final int pageSize;
  final int shown;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    final from = total == 0 ? 0 : (page - 1) * pageSize + 1;
    final to = total == 0 ? 0 : from + shown - 1;
    final pages = _visiblePages();
    return Row(
      children: [
        Text(
          'Showing ${Fmt.count(from)} to ${Fmt.count(to)} of ${Fmt.count(total)} entries',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const Spacer(),
        _PageButton(
          icon: Icons.chevron_left_rounded,
          onTap: page > 1 ? () => onPage(page - 1) : null,
        ),
        for (final p in pages)
          p == null
              ? const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Text('…'),
                )
              : _PageButton(label: '$p', selected: p == page, onTap: () => onPage(p)),
        _PageButton(
          icon: Icons.chevron_right_rounded,
          onTap: page < totalPages ? () => onPage(page + 1) : null,
        ),
      ],
    );
  }

  List<int?> _visiblePages() {
    if (totalPages <= 7) return [for (var i = 1; i <= totalPages; i++) i];
    final set = <int>{1, totalPages, page - 1, page, page + 1}
        .where((p) => p >= 1 && p <= totalPages)
        .toList()
      ..sort();
    final out = <int?>[];
    for (var i = 0; i < set.length; i++) {
      if (i > 0 && set[i] - set[i - 1] > 1) out.add(null);
      out.add(set[i]);
    }
    return out;
  }
}

class _PageButton extends StatelessWidget {
  const _PageButton({this.label, this.icon, this.selected = false, this.onTap});

  final String? label;
  final IconData? icon;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: Material(
        color: selected ? primary : AppColors.white,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minWidth: 32),
            height: 32,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: selected ? primary : AppColors.border),
            ),
            child: icon != null
                ? Icon(icon, size: 18, color: onTap == null ? AppColors.border : AppColors.textPrimary)
                : Text(
                    label!,
                    style: GoogleFonts.poppins(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? Colors.white : AppColors.textPrimary,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
