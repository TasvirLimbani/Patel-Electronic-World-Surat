import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/core_providers.dart';
import '../../core/providers/refresh.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/breakpoints.dart';
import '../widgets/offline_banner.dart';
import 'bottom_nav.dart';
import 'fab_menu.dart';
import 'side_nav.dart';

/// Hosts the four tabs. Mobile: bottom navigation. Desktop: sidebar.
/// Each tab keeps its own state (StatefulShellRoute.indexedStack).
class HomeShell extends ConsumerWidget {
  const HomeShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  void _select(int index) => shell.goBranch(index, initialLocation: index == shell.currentIndex);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Reload data when the connection comes back.
    ref.listen(isOnlineProvider, (prev, next) {
      if (prev?.value == false && next.value == true) refreshBusinessData(ref);
    });

    final desktop = Breakpoints.isDesktop(context);
    final showFab = !desktop && shell.currentIndex != 3;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    final content = Column(
      children: [
        const OfflineBanner(),
        Expanded(child: shell),
      ],
    );

    final scaffold = Scaffold(
      backgroundColor: AppColors.background,
      body: desktop
          ? Row(
              children: [
                SideNav(index: shell.currentIndex, onSelect: _select),
                Expanded(child: content),
              ],
            )
          : content,
      bottomNavigationBar:
          desktop ? null : AppBottomNav(index: shell.currentIndex, onSelect: _select),
    );

    return Stack(
      children: [
        scaffold,
        if (showFab)
          Positioned.fill(
            child: FabMenu(
              bottom: kBottomNavHeight + bottomInset + 16,
              actions: [
                FabAction(
                  label: 'Add Job',
                  icon: Icons.assignment_add,
                  color: Theme.of(context).colorScheme.primary,
                  onTap: () => context.push('/jobs/new'),
                ),
                FabAction(
                  label: 'Add Customer',
                  icon: Icons.person_add_alt_1_rounded,
                  color: AppColors.success,
                  onTap: () => context.push('/customers/new'),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
