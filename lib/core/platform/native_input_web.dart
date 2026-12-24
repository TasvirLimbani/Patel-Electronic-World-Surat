import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// True only in iPhone/iPad browsers and Home Screen apps.
bool get needsNativeInput => defaultTargetPlatform == TargetPlatform.iOS;

/// A real `<input>` the user taps directly.
///
/// Flutter's text fields focus a hidden input from script. In the iOS Home
/// Screen app the login fields got that focus but the keyboard never opened.
class NativeInput {
  NativeInput({
    required this.controller,
    required String placeholder,
    required String autocomplete,
    required String inputMode,
    required String enterKeyHint,
    required bool obscure,
    required VoidCallback onEnter,
    required ValueChanged<bool> onFocusChange,
  }) {
    _input
      ..type = obscure ? 'password' : 'text'
      ..name = autocomplete
      ..placeholder = placeholder
      ..value = controller.text
      ..autocapitalize = 'none'
      ..spellcheck = false
      ..setAttribute('autocomplete', autocomplete)
      ..setAttribute('autocorrect', 'off')
      ..setAttribute('inputmode', inputMode)
      ..setAttribute('enterkeyhint', enterKeyHint)
      ..setAttribute('aria-label', placeholder)
      // 16px or more, or iOS zooms the page. The page itself disables text
      // selection and touch handling (Flutter does), so re-enable both here.
      ..style.cssText = 'width:100%;height:100%;box-sizing:border-box;margin:0;padding:0;'
          'border:0;outline:0;background:transparent;color:#171923;'
          'font:400 16px Poppins,-apple-system,sans-serif;-webkit-appearance:none;'
          '-webkit-user-select:text;user-select:text;touch-action:manipulation;';

    _input.oninput = ((web.Event _) {
      controller.text = _input.value;
    }).toJS;
    _input.onfocus = ((web.Event _) => onFocusChange(true)).toJS;
    _input.onblur = ((web.Event _) => onFocusChange(false)).toJS;
    _input.onkeydown = ((web.KeyboardEvent e) {
      // Keep Flutter's keyboard shortcuts away from what is being typed.
      e.stopPropagation();
      if (e.key == 'Enter' && !e.isComposing) {
        e.preventDefault();
        onEnter();
      }
    }).toJS;
    controller.addListener(_syncFromController);
  }

  final TextEditingController controller;
  final web.HTMLInputElement _input = web.HTMLInputElement();

  late final Widget view = HtmlElementView.fromTagName(
    tagName: 'div',
    onElementCreated: (element) {
      (element as web.HTMLElement)
        ..style.width = '100%'
        ..style.height = '100%'
        ..append(_input);
    },
  );

  void _syncFromController() {
    if (_input.value != controller.text) _input.value = controller.text;
  }

  void setObscure(bool value) => _input.type = value ? 'password' : 'text';
  void focus() => _input.focus();
  void blur() => _input.blur();

  void dispose() {
    controller.removeListener(_syncFromController);
    _input
      ..oninput = null
      ..onfocus = null
      ..onblur = null
      ..onkeydown = null;
  }
}
