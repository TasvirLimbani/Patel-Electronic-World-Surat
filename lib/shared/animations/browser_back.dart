import 'browser_back_stub.dart' if (dart.library.js_interop) 'browser_back_web.dart' as impl;

/// Tracks browser-initiated back navigation (iOS swipe-back, browser back
/// button). The browser already animates those, so the Flutter reverse
/// transition must be skipped or the old page flashes back on screen.
class BrowserBack {
  BrowserBack._();

  static DateTime? _last;

  /// Call once at startup (no-op off the web).
  static void init() => impl.listenPopState(() => _last = DateTime.now());

  /// True for a short window after a browser `popstate` event.
  static bool get isRecent {
    final t = _last;
    return t != null && DateTime.now().difference(t) < const Duration(milliseconds: 700);
  }
}
