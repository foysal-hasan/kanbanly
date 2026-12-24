import 'package:intl/intl.dart';

/// Display formatting helpers.
abstract final class Fmt {
  static String money(num value, {String symbol = r'$', int decimals = 2}) =>
      NumberFormat.currency(
        symbol: symbol,
        decimalDigits: decimals,
      ).format(value);

  static String compact(num value) => NumberFormat.compact().format(value);

  static String number(num value, {int decimals = 0}) =>
      NumberFormat.decimalPatternDigits(decimalDigits: decimals).format(value);

  /// [ratio] of 0.25 becomes `25%`.
  static String percent(num ratio, {int decimals = 0}) =>
      '${(ratio * 100).toStringAsFixed(decimals)}%';

  /// `23 Dec`
  static String dayMonth(DateTime d) => DateFormat('d MMM').format(d);

  /// `23 Dec 2026`
  static String date(DateTime d) => DateFormat('d MMM y').format(d);

  /// `Wed, 23 Dec`
  static String weekday(DateTime d) => DateFormat('EEE, d MMM').format(d);

  /// `14:05`
  static String time(DateTime d) => DateFormat.Hm().format(d);

  static String pattern(String pattern, DateTime d) =>
      DateFormat(pattern).format(d);

  /// `05:09` or `1:05:09`
  static String clock(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final tail = '${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}';
    return d.inHours > 0 ? '${d.inHours}:$tail' : tail;
  }

  static String ago(DateTime d) {
    final diff = DateTime.now().difference(d);
    if (diff.inMinutes < 1) return 'just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return dayMonth(d);
  }
}

extension DateOnly on DateTime {
  DateTime get dateOnly => DateTime(year, month, day);

  bool isSameDay(DateTime other) => dateOnly == other.dateOnly;
}
