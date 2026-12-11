import 'package:flutter_test/flutter_test.dart';
import 'package:patelelectronicworld/core/theme/app_colors.dart';
import 'package:patelelectronicworld/core/utils/formatters.dart';
import 'package:patelelectronicworld/core/utils/validators.dart';

void main() {
  test('phone validation and API format', () {
    expect(Validators.phone('9876543210'), isNull);
    expect(Validators.phone('+91 98765 43210'), isNull);
    expect(Validators.phone('12345'), isNotNull);
    expect(Validators.phone(''), isNotNull);
    expect(Validators.toApiPhone('98765 43210'), '+919876543210');
    expect(Validators.localDigits('+919377020444'), '9377020444');
  });

  test('amount validation', () {
    expect(Validators.amount('3000'), isNull);
    expect(Validators.amount('3000.50'), isNull);
    expect(Validators.amount(''), isNotNull);
    expect(Validators.amount('abc'), isNotNull);
  });

  test('formatting', () {
    expect(Fmt.apiAmount(3000), '3000.00');
    expect(Fmt.phone('+919377020444'), '+91 93770 20444');
    expect(Fmt.initials('milan bhai'), 'MB');
    expect(Fmt.money(24850), contains('24,850'));
    expect(Fmt.monthKeyLong('2026-12'), 'December 2026');
  });

  test('hex colours round-trip', () {
    final c = AppColors.parseHex('#2563EB')!;
    expect(AppColors.toHex(c), '#2563EB');
    expect(Validators.hexColor('#12345'), isNotNull);
  });
}
