import 'package:flutter/widgets.dart';

class Breakpoints {
  Breakpoints._();

  /// At or above this width the app switches to the sidebar layout.
  static const double desktop = 1000;
  static const double tablet = 640;
  static const double maxContentWidth = 1320;
  static const double formMaxWidth = 640;

  static bool isDesktop(BuildContext context) => MediaQuery.sizeOf(context).width >= desktop;
  static bool isTablet(BuildContext context) => MediaQuery.sizeOf(context).width >= tablet;
}
