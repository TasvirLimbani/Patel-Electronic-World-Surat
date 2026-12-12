import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants/app_constants.dart';
import '../../core/platform/web_shell.dart';
import '../../core/theme/app_colors.dart';
import '../../shared/widgets/ew_logo.dart';
import '../auth/providers/auth_provider.dart';
import '../settings/providers/settings_providers.dart';

/// Screen 1. Pixel-matches the HTML loading screen in web/index.html (same
/// gradient, logo size/position and spinner), which is only removed once
/// this screen is drawn: the hand-off is invisible, no blink.
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  /// Logo width; keep equal to `#ew-shell img` in web/index.html.
  static const double logoWidth = 200;

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _bg =
      AnimationController(vsync: this, duration: const Duration(seconds: 6))..repeat();
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // Start loading business settings (theme colour) in parallel.
    ref.read(settingsProvider);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _start();
  }

  Future<void> _start() async {
    // 1. Draw the logo before uncovering it, so it never pops in.
    try {
      await precacheImage(const AssetImage(kLogoAsset), context);
    } catch (_) {}
    if (!mounted) return;
    await WidgetsBinding.instance.endOfFrame;
    await WidgetsBinding.instance.endOfFrame;
    hideWebLoadingShell();

    // 2. Short, steady stay: at least 700 ms, and wait (max 2 s) for the
    //    business settings so the theme colour doesn't change afterwards.
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 700)),
      ref
          .read(settingsProvider.future)
          .then((_) {}, onError: (_) {})
          .timeout(const Duration(seconds: 2), onTimeout: () {}),
    ]);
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
            // Static (no entrance animation): it must sit exactly where the
            // HTML loading screen's logo is.
            Center(
              child: Image.asset(
                kLogoAsset,
                width: SplashScreen.logoWidth,
                fit: BoxFit.contain,
                gaplessPlayback: true,
              ),
            ),
            // Tagline just under the logo, without moving the logo.
            Center(
              child: Transform.translate(
                offset: const Offset(0, SplashScreen.logoWidth * 0.475 + 46),
                child: Text(
                  AppConstants.tagline,
                  textAlign: TextAlign.center,
                  style: t.bodyMedium?.copyWith(color: const Color(0xFF4A5164), height: 1.5),
                ).animate(delay: 200.ms).fadeIn(duration: 400.ms).slideY(begin: 0.3),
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
                ),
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
