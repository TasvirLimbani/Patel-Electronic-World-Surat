import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/ew_logo.dart';
import '../auth/providers/auth_provider.dart';
import '../settings/providers/settings_providers.dart';

/// Screen 1: animated logo on a lavender gradient, then straight on to the
/// dashboard (saved session) or login.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bg =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();

  @override
  void initState() {
    super.initState();
    // Start loading business settings (theme colour) in parallel.
    ref.read(settingsProvider);
    _continue();
  }

  Future<void> _continue() async {
    // Long enough for the intro animation, no artificial waiting beyond it.
    await Future<void>.delayed(const Duration(milliseconds: 1300));
    if (!mounted) return;
    final signedIn = ref.read(authProvider) != null;
    context.go(signedIn ? '/dashboard' : '/login');
  }

  @override
  void dispose() {
    _bg.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final t = Theme.of(context).textTheme;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.lavenderGradient),
        child: Stack(
          children: [
            // Soft drifting colour blobs.
            AnimatedBuilder(
              animation: _bg,
              builder: (context, _) {
                final a = _bg.value * 2 * math.pi;
                return Stack(
                  children: [
                    _Blob(
                      color: primary.withValues(alpha: 0.14),
                      size: 320,
                      left: -80 + 30 * math.sin(a),
                      top: -60 + 20 * math.cos(a),
                    ),
                    _Blob(
                      color: AppColors.purple.withValues(alpha: 0.12),
                      size: 380,
                      right: -120 + 25 * math.cos(a),
                      bottom: -100 + 30 * math.sin(a),
                    ),
                  ],
                );
              },
            ),
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const EwLogo(markSize: 92)
                      .animate()
                      .fadeIn(duration: 500.ms)
                      .scale(
                        begin: const Offset(0.7, 0.7),
                        duration: 700.ms,
                        curve: Curves.easeOutBack,
                      ),
                  const SizedBox(height: 22),
                  Text(
                    AppConstants.tagline,
                    textAlign: TextAlign.center,
                    style: t.bodyMedium?.copyWith(color: const Color(0xFF4A5164), height: 1.5),
                  ).animate(delay: 350.ms).fadeIn(duration: 500.ms).slideY(begin: 0.3),
                ],
              ),
            ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 72,
              child: Center(
                child: SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(strokeWidth: 3, color: primary),
                ).animate(delay: 500.ms).fadeIn(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.color, required this.size, this.left, this.top, this.right, this.bottom});

  final Color color;
  final double size;
  final double? left, top, right, bottom;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top,
      right: right,
      bottom: bottom,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [color, color.withValues(alpha: 0)]),
        ),
      ),
    );
  }
}
