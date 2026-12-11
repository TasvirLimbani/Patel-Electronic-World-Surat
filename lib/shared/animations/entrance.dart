import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

extension EntranceAnimation on Widget {
  /// Fade + slide-up entrance, staggered by [index] (capped so long lists
  /// don't wait).
  Widget entrance({int index = 0, double offset = 0.06}) {
    final delay = Duration(milliseconds: 40 * (index.clamp(0, 8)));
    return animate(delay: delay)
        .fadeIn(duration: 320.ms, curve: Curves.easeOut)
        .slideY(begin: offset, end: 0, duration: 320.ms, curve: Curves.easeOutCubic);
  }
}
