import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/breakpoints.dart';

/// Header for a top-level tab (Jobs, Customers, Settings).
/// Mobile: white bar like the approved screens. Desktop: page title row.
class TabHeader extends StatelessWidget {
  const TabHeader({super.key, required this.title, this.actions = const [], this.subtitle, this.bottom});

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final desktop = Breakpoints.isDesktop(context);
    final t = Theme.of(context).textTheme;
    final titleRow = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: t.titleLarge?.copyWith(fontSize: desktop ? 24 : 20)),
              if (subtitle != null) Text(subtitle!, style: t.bodySmall),
            ],
          ),
        ),
        ...actions,
      ],
    );
    if (desktop) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(32, 28, 32, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [titleRow, if (bottom != null) ...[const SizedBox(height: 16), bottom!]],
        ),
      );
    }
    return Container(
      color: AppColors.white,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 8, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(height: 44, child: titleRow),
              if (bottom != null) ...[
                const SizedBox(height: 10),
                Padding(padding: const EdgeInsets.only(right: 10), child: bottom!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// "Updated 10:45 AM" freshness label.
class UpdatedLabel extends StatelessWidget {
  const UpdatedLabel({super.key, required this.at, this.refreshing = false});

  final DateTime? at;
  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    if (at == null && !refreshing) return const SizedBox.shrink();
    final hh = at == null
        ? ''
        : '${(at!.hour % 12 == 0 ? 12 : at!.hour % 12)}:${at!.minute.toString().padLeft(2, '0')} '
            '${at!.hour < 12 ? 'AM' : 'PM'}';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (refreshing)
          const SizedBox(
            width: 10,
            height: 10,
            child: CircularProgressIndicator(strokeWidth: 1.6),
          )
        else
          const Icon(Icons.check_circle, size: 11, color: AppColors.success),
        const SizedBox(width: 5),
        Text(
          refreshing ? 'Refreshing…' : 'Updated $hh',
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}
