import 'package:flutter/material.dart';

/// The approved Patel Electronic World palette.
class AppColors {
  AppColors._();

  static const Color primary = Color(0xFF3478F6);
  static const Color deepBlue = Color(0xFF2563EB);
  static const Color lightBlue = Color(0xFFEAF2FF);
  static const Color lavender = Color(0xFFE9E9FF);
  static const Color background = Color(0xFFF5F7FC);
  static const Color white = Color(0xFFFFFFFF);
  static const Color textPrimary = Color(0xFF171923);
  static const Color textSecondary = Color(0xFF8B91A1);
  static const Color success = Color(0xFF25B96A);
  static const Color pending = Color(0xFFF5A623);
  static const Color reject = Color(0xFFEF4444);
 
  static const Color border = Color(0xFFE8EBF3);
  static const Color divider = Color(0xFFF0F2F8);
  static const Color inputFill = Color(0xFFF8F9FD);
  static const Color purple = Color(0xFF7C5CFC);

  /// Avatar colours, cycled by customer id (screenshot: purple, blue, green, amber, pink).
  static const List<Color> avatarColors = [
    Color(0xFF8B5CF6),
    Color(0xFF3478F6),
    Color(0xFF25B96A),
    Color(0xFFF5A623),
    Color(0xFFEC4899),
    Color(0xFF06B6D4),
  ];

  /// Theme colour choices offered in Settings (the saved value is any hex).
  static const List<Color> themeChoices = [
    Color(0xFF2563EB),
    Color(0xFF3478F6),
    Color(0xFF4F46E5),
    Color(0xFF7C3AED),
    Color(0xFF0891B2),
    Color(0xFF059669),
    Color(0xFFDB2777),
    Color(0xFFEA580C),
  ];

  static Color? parseHex(String? hex) {
    if (hex == null) return null;
    var h = hex.trim().replaceFirst('#', '');
    if (h.length == 6) h = 'FF$h';
    if (h.length != 8) return null;
    final v = int.tryParse(h, radix: 16);
    return v == null ? null : Color(v);
  }

  static String toHex(Color c) {
    final rgb = c.toARGB32() & 0xFFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  /// Soft splash/login background gradient.
  static const LinearGradient lavenderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFFFFFFF), Color(0xFFF1F0FF), Color(0xFFE4E4FF)],
  );

  static LinearGradient brandGradient(Color primary) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color.lerp(primary, Colors.white, 0.12)!, Color.lerp(primary, Colors.black, 0.12)!],
      );

  static List<BoxShadow> softShadow = [
    BoxShadow(
      color: const Color(0xFF1E3A8A).withValues(alpha: 0.06),
      blurRadius: 18,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> glow(Color c) => [
        BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 16, offset: const Offset(0, 6)),
      ];
}
