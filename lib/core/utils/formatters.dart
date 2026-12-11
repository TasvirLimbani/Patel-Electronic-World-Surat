import 'package:intl/intl.dart';

class Fmt {
  Fmt._();

  static final NumberFormat _inr = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );
  static final NumberFormat _inrDecimals = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );
  static final NumberFormat _count = NumberFormat.decimalPattern('en_IN');
  static final NumberFormat _compact = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  /// ₹24,850 — whole rupees, or two decimals when there are paise.
  static String money(double value) {
    final hasPaise = (value - value.truncateToDouble()).abs() > 0.001;
    return hasPaise ? _inrDecimals.format(value) : _inr.format(value);
  }

  static String moneyCompact(double value) => _compact.format(value);

  static String count(int value) => _count.format(value);

  static String dateLong(DateTime d) => DateFormat('EEEE, d MMMM yyyy').format(d);

  static String dateTime(DateTime? d) =>
      d == null ? '—' : DateFormat('d MMM yyyy, hh:mm a').format(d);

  static String dateShort(DateTime? d) => d == null ? '—' : DateFormat('d MMM yyyy').format(d);

  static String time(DateTime? d) => d == null ? '' : DateFormat('hh:mm a').format(d);

  /// "Today", "Yesterday" or "9 Dec" — used on job cards.
  static String relativeDay(DateTime? d) {
    if (d == null) return '';
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Yesterday';
    if (d.year == now.year) return DateFormat('d MMM').format(d);
    return DateFormat('d MMM yy').format(d);
  }

  /// "2026-12" → "December 2026".
  static String monthKeyLong(String key) {
    final d = monthKeyToDate(key);
    return d == null ? key : DateFormat('MMMM yyyy').format(d);
  }

  /// "2026-12" → "Dec".
  static String monthKeyShort(String key) {
    final d = monthKeyToDate(key);
    return d == null ? key : DateFormat('MMM').format(d);
  }

  static String monthKey(DateTime d) => DateFormat('yyyy-MM').format(d);

  static String dayKey(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  static DateTime? monthKeyToDate(String key) => DateTime.tryParse('$key-01');

  /// "+919377020444" → "+91 93770 20444"; leaves other formats readable.
  static String phone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) {
      final n = digits.substring(2);
      return '+91 ${n.substring(0, 5)} ${n.substring(5)}';
    }
    if (digits.length == 10) return '${digits.substring(0, 5)} ${digits.substring(5)}';
    return raw;
  }

  static String initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }

  /// "milan bhai" → "Milan Bhai" for display only.
  static String titleCase(String s) => s
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');

  /// Amount as the API expects it: "3000.00".
  static String apiAmount(double value) => value.toStringAsFixed(2);
}
