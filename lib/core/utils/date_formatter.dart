import 'package:intl/intl.dart';

/// Date formatting helpers.
///
/// Formatting is locale aware: for the Arabic locale the intl library is
/// expected to be initialized with `initializeDateFormatting('ar')` during
/// app startup.
class DateFormatter {
  DateFormatter._();

  static DateFormat _dateFormat(String locale, {required String pattern}) =>
      DateFormat(pattern, locale == 'ar' ? 'ar' : 'en_US');

  /// Compact date: `12 Jan 2026`.
  static String formatShort(DateTime date, {String locale = 'en'}) =>
      _dateFormat(locale, pattern: 'd MMM y').format(date);

  /// Medium date: `12 January 2026`.
  static String formatMedium(DateTime date, {String locale = 'en'}) =>
      _dateFormat(locale, pattern: 'd MMMM y').format(date);

  /// Month + year: `Jan 2026`.
  static String monthYear(DateTime date, {String locale = 'en'}) =>
      _dateFormat(locale, pattern: 'MMM y').format(date);

  /// Year only: `2026`.
  static String year(DateTime date, {String locale = 'en'}) =>
      DateFormat.y(locale == 'ar' ? 'ar' : 'en_US').format(date);

  /// Time: `14:30`.
  static String time(DateTime date, {String locale = 'en'}) =>
      DateFormat.Hm(locale == 'ar' ? 'ar' : 'en_US').format(date);

  /// Weekday name: `Friday`.
  static String weekday(DateTime date, {String locale = 'en'}) =>
      DateFormat.EEEE(locale == 'ar' ? 'ar' : 'en_US').format(date);

  /// Full date and time for exports.
  static String full(DateTime date, {String locale = 'en'}) =>
      _dateFormat(locale, pattern: 'yyyy-MM-dd HH:mm').format(date);

  /// The relative day label used to group the expense list.
  ///
  /// Returns one of `today`, `yesterday` or a short date string.
  static String dayGroupLabel(DateTime date, {required String locale}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final difference = today.difference(day).inDays;
    if (difference == 0) return _t(locale, 'today');
    if (difference == 1) return _t(locale, 'yesterday');
    return formatShort(date, locale: locale);
  }

  static String _t(String locale, String key) {
    if (locale == 'ar') {
      switch (key) {
        case 'today':
          return 'اليوم';
        case 'yesterday':
          return 'أمس';
      }
    }
    return key == 'today' ? 'Today' : 'Yesterday';
  }
}
