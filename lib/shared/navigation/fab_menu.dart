import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../core/theme/app_colors.dart';

class FabAction {
  const FabAction({required this.label, required this.icon, required this.color, required this.onTap});

  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

/// The expanding "+" button (screen 13): dims the screen, slides out the
/// actions with labels, and rotates "+" into "×".
class FabMenu extends StatefulWidget {
  const FabMenu({super.key, required this.actions, required this.bottom, this.right = 18});

  final List<FabAction> actions;
  final double bottom;
  final double right;

  @override
  State<FabMenu> createState() => _FabMenuState();
}

class _FabMenuState extends State<FabMenu> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
    reverseDuration: const Duration(milliseconds: 220),
  );

  bool get _open => _c.status == AnimationStatus.forward || _c.status == AnimationStatus.completed;

  void _toggle() => _open ? _c.reverse() : _c.forward();

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((_) => setState(() {}));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final curved = CurvedAnimation(parent: _c, curve: Curves.easeOutBack, reverseCurve: Curves.easeIn);
    // Sits above the Scaffold, so it needs its own Material for text styling.
    return Material(
      type: MaterialType.transparency,
      child: _buildStack(primary, curved),
    );
  }

  Widget _buildStack(Color primary, Animation<double> curved) {
    return Stack(
      children: [
        // Overlay
        if (_c.status != AnimationStatus.dismissed)
          Positioned.fill(
            child: GestureDetector(
              onTap: _toggle,
              child: FadeTransition(
                opacity: _c,
                child: Container(color: const Color(0xFF1E2140).withValues(alpha: 0.35)),
              ),
            ),
          ),
        Positioned(
          right: widget.right,
          bottom: widget.bottom,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_c.status != AnimationStatus.dismissed)
                for (var i = 0; i < widget.actions.length; i++)
                  _ActionRow(
                    action: widget.actions[i],
                    animation: CurvedAnimation(
                      parent: _c,
                      curve: Interval(
                        0.1 * (widget.actions.length - 1 - i),
                        1,
                        curve: Curves.easeOutBack,
                      ),
                      reverseCurve: Curves.easeIn,
                    ),
                    onTap: () {
                      _c.reverse();
                      widget.actions[i].onTap();
                    },
                  ),
              Tooltip(
                message: _open ? 'Close' : 'Quick add',
                child: GestureDetector(
                  onTap: _toggle,
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: AnimatedBuilder(
                      animation: curved,
                      builder: (context, child) => Transform.rotate(
                        angle: curved.value * 0.785398, // 45°
                        child: child,
                      ),
                      child: Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: AppColors.brandGradient(primary),
                          boxShadow: AppColors.glow(primary),
                        ),
                        child: const Icon(Icons.add_rounded, color: Colors.white, size: 30),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.action, required this.animation, required this.onTap});

  final FabAction action;
  final Animation<double> animation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final v = animation.value.clamp(0.0, 1.2);
        return Opacity(
          opacity: animation.value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1 - v) * 24),
            child: Transform.scale(scale: 0.6 + 0.4 * v, alignment: Alignment.centerRight, child: child),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.only(bottom: 14, right: 4),
        child: GestureDetector(
          onTap: onTap,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: AppColors.softShadow,
                  ),
                  child: Text(
                    action.label,
                    style: GoogleFonts.poppins(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: action.color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: AppColors.glow(action.color),
                  ),
                  child: Icon(action.icon, color: Colors.white, size: 22),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
