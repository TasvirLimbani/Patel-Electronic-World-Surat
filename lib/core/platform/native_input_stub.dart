import 'package:flutter/widgets.dart';

/// True only in iPhone/iPad browsers and Home Screen apps.
bool get needsNativeInput => false;

/// Off the web there is no HTML input; [needsNativeInput] is always false.
class NativeInput {
  NativeInput({
    required TextEditingController controller,
    required String placeholder,
    required String autocomplete,
    required String inputMode,
    required String enterKeyHint,
    required bool obscure,
    required VoidCallback onEnter,
    required ValueChanged<bool> onFocusChange,
  });

  Widget get view => const SizedBox.shrink();
  void setObscure(bool value) {}
  void focus() {}
  void blur() {}
  void dispose() {}
}
