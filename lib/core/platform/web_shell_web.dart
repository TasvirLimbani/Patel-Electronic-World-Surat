import 'dart:js_interop';
import 'dart:js_interop_unsafe';

void hideShell() {
  if (globalContext.has('ewHideShell')) globalContext.callMethod('ewHideShell'.toJS);
}
