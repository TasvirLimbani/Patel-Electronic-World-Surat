import 'dart:js_interop';
import 'dart:js_interop_unsafe';

void listenPopState(void Function() onPop) {
  globalContext.callMethod(
    'addEventListener'.toJS,
    'popstate'.toJS,
    ((JSAny? _) => onPop()).toJS,
  );
}
