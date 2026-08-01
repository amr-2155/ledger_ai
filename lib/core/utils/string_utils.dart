/// Small, reusable string helpers.
class StringUtils {
  StringUtils._();

  /// Capitalizes the first letter of a string.
  static String capitalize(String value) {
    if (value.isEmpty) return value;
    return value[0].toUpperCase() + value.substring(1);
  }

  /// Whether a string is null, empty or only whitespace.
  static bool isBlank(String? value) =>
      value == null || value.trim().isEmpty;

  /// Normalizes a string for loose matching (lowercase, collapsed spaces).
  static String normalize(String? value) =>
      (value ?? '').trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  /// Attempts to parse an amount that may contain currency symbols and
  /// thousands separators, e.g. `"1,234.50"` or `"1234,5"`.
  static double? tryParseAmount(String value) {
    var cleaned = value.trim().replaceAll(RegExp(r'[^\d.,-]'), '');
    if (cleaned.isEmpty) return null;
    if (cleaned.startsWith(',')) cleaned = cleaned.substring(1);
    if (cleaned.endsWith('.')) cleaned = cleaned.substring(0, cleaned.length - 1);
    final hasBothSeparators = cleaned.contains('.') && cleaned.contains(',');
    if (hasBothSeparators) {
      final lastComma = cleaned.lastIndexOf(',');
      final lastDot = cleaned.lastIndexOf('.');
      final decimalSeparator = lastComma > lastDot ? ',' : '.';
      cleaned = cleaned.replaceAll(
        decimalSeparator == ',' ? '.' : ',',
        '',
      );
      cleaned = cleaned.replaceAll(decimalSeparator, '.');
    } else if (cleaned.contains(',')) {
      final commaCount = cleaned.split(',').length - 1;
      final dotCount = cleaned.split('.').length - 1;
      if (commaCount == 1 && dotCount == 0) {
        cleaned = cleaned.replaceAll(',', '.');
      } else if (commaCount > 1) {
        cleaned = cleaned.replaceAll(',', '');
      }
    }
    return double.tryParse(cleaned);
  }
}
