import 'web_shell_stub.dart' if (dart.library.js_interop) 'web_shell_web.dart' as impl;

/// The HTML loading screen in web/index.html stays on top until Flutter's
/// splash is drawn with the same logo, then fades out: no blink between the
/// two splashes. No-op off the web.
void hideWebLoadingShell() => impl.hideShell();
