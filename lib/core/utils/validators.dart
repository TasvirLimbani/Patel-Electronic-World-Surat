import '../constants/app_constants.dart';

class Validators {
  Validators._();

  static String? required(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required';
    return null;
  }

  /// Accepts a 10-digit Indian mobile number, with or without +91.
  static String? phone(String? value, {bool isRequired = true}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return isRequired ? 'Phone number is required' : null;
    final digits = localDigits(v);
    if (digits.length != 10) return 'Enter a valid 10-digit phone number';
    if (!RegExp(r'^[6-9]').hasMatch(digits)) return 'Enter a valid mobile number';
    return null;
  }

  static String? amount(String? value) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return 'Amount is required';
    final n = double.tryParse(v);
    if (n == null) return 'Enter a valid amount';
    if (n < 0) return 'Amount cannot be negative';
    if (n > 99999999) return 'Amount is too large';
    return null;
  }

  static String? email(String? value, {bool isRequired = false}) {
    final v = (value ?? '').trim();
    if (v.isEmpty) return isRequired ? 'Email is required' : null;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(v)) return 'Enter a valid email';
    return null;
  }

  static String? hexColor(String? value) {
    final v = (value ?? '').trim();
    if (!RegExp(r'^#?[0-9a-fA-F]{6}$').hasMatch(v)) return 'Use a hex colour like #2563EB';
    return null;
  }

  /// The last 10 digits of a phone number, without country code.
  static String localDigits(String value) {
    var digits = value.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 12 && digits.startsWith('91')) digits = digits.substring(2);
    if (digits.length == 11 && digits.startsWith('0')) digits = digits.substring(1);
    return digits;
  }

  /// "93770 20444" → "+919377020444" (the format used by the API sample).
  static String toApiPhone(String value) =>
      '${AppConstants.phoneCountryCode}${localDigits(value)}';
}
