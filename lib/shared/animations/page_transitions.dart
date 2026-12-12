import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:go_router/go_router.dart';

import 'browser_back.dart';

/// Page used for every routed sub-page.
///
/// iOS (app and web/PWA): native-style Cupertino slide with Flutter's own
/// edge swipe-back. Safari's swipe is blocked in web/index.html, because it
/// flashes the old page after Flutter repaints late.
/// Other platforms: fade + gentle slide.
Page<void> fadeSlidePage(GoRouterState state, Widget child) {
  if (defaultTargetPlatform == TargetPlatform.iOS) {
    return _SwipeBackPage(key: state.pageKey, name: state.uri.toString(), child: child);
  }
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    transitionsBuilder: (context, animation, secondary, child) {
      // Browser back already happened: hide the leaving page at once instead
      // of replaying our reverse transition.
      if (animation.status == AnimationStatus.reverse && BrowserBack.isRecent) {
        return const SizedBox.shrink();
      }
      final curved = CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween(begin: const Offset(0.04, 0), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Plain fade, for splash → login/home.
CustomTransitionPage<void> fadePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 450),
    transitionsBuilder: (context, animation, secondary, child) =>
        animation.status == AnimationStatus.reverse && BrowserBack.isRecent
            ? const SizedBox.shrink()
            : FadeTransition(opacity: animation, child: child),
  );
}

/// Cupertino page with swipe-back that also skips its reverse animation
/// when the pop came from the browser (e.g. browser back button).
class _SwipeBackPage extends Page<void> {
  const _SwipeBackPage({super.key, super.name, required this.child});

  final Widget child;

  @override
  Route<void> createRoute(BuildContext context) => _SwipeBackRoute(this);
}

class _SwipeBackRoute extends PageRoute<void> with CupertinoRouteTransitionMixin<void> {
  _SwipeBackRoute(_SwipeBackPage page) : super(settings: page);

  _SwipeBackPage get _page => settings as _SwipeBackPage;

  @override
  DelegatedTransitionBuilder? get delegatedTransition => CupertinoPageTransition.delegatedTransition;

  @override
  Widget buildContent(BuildContext context) => _page.child;

  @override
  String? get title => null;

  @override
  bool get maintainState => true;

  @override
  bool get fullscreenDialog => false;

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (animation.status == AnimationStatus.reverse &&
        !navigator!.userGestureInProgress &&
        BrowserBack.isRecent) {
      return const SizedBox.shrink();
    }
    return super.buildTransitions(context, animation, secondaryAnimation, child);
  }
}
