import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../widgets/ew_logo.dart';
import 'nav_items.dart';

const double kSideNavWidth = 232;

/// Desktop sidebar (screens 14 & 15 of the approved design).
class SideNav extends StatelessWidget {
  const SideNav({super.key, required this.index, this.onSelect});

  final int index;

  /// Defaults to `context.go(path)`.
  final ValueChanged<int>? onSelect;

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Container(
      width: kSideNavWidth,
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(right: BorderSide(color: AppColors.divider)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(22, 26, 16, 28),
              child: EwLogo(markSize: 34, horizontal: true),
            ),
            for (var i = 0; i < navItems.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                child: _SideItem(
                  item: navItems[i],
                  selected: i == index,
                  color: primary,
                  onTap: () {
                    if (onSelect != null) {
                      onSelect!(i);
                    } else {
                      context.go(navItems[i].path);
                    }
                  },
                ),
              ),
            const Spacer(),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                'Jobs & Customer\nManagement System',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SideItem extends StatefulWidget {
  const _SideItem({
    required this.item,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final NavItem item;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  State<_SideItem> createState() => _SideItemState();
}

class _SideItemState extends State<_SideItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final selected = widget.selected;
    final fg = selected ? widget.color : const Color(0xFF4A5164);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: selected
                ? widget.color.withValues(alpha: 0.1)
                : (_hover ? AppColors.background : Colors.transparent),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(selected ? widget.item.activeIcon : widget.item.icon, size: 20, color: fg),
              const SizedBox(width: 12),
              Text(
                widget.item.label,
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: fg,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
