import 'package:intl/intl.dart';

import '../constants/currencies.dart';

/// Formats monetary values consistently across the app.
///
/// Numbers always use Western (Latin) digits regardless of the app language
/// so amounts stay unambiguous, while the currency symbol and its position
/// adapt to the active locale.
class MoneyFormatter {
  MoneyFormatter._();

  /// Formats [amount] in [currencyCode] with the symbol in the right
  /// position for [locale].
  ///
  /// Example: `MoneyFormatter.format(250, 'EGP')` -> `"E£250.00"`.
  static String format(
    double amount, {
    required String currencyCode,
    String locale = 'en',
    int decimalDigits = 2,
  }) {
    final symbol = Currencies.symbolFor(currencyCode);
    final number = NumberFormat.decimalPatternDigits(
      locale: 'en_US',
      decimalDigits: decimalDigits,
    ).format(amount);
    final isArabic = locale == 'ar';
    return isArabic ? '$number $symbol' : '$symbol$number';
  }

  /// Formats an amount without a currency symbol.
  static String number(double amount, {int decimalDigits = 2}) {
    return NumberFormat.decimalPatternDigits(
      locale: 'en_US',
      decimalDigits: decimalDigits,
    ).format(amount);
  }
}
