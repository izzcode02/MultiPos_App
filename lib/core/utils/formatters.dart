import 'package:intl/intl.dart';

final NumberFormat _moneyFormat = NumberFormat('#,##0.00');
final DateFormat _dayFormat = DateFormat('EEE, d MMM y');
final DateFormat _shortDayFormat = DateFormat('EEE');
final DateFormat _dateTimeFormat = DateFormat('d MMM y, h:mm a');
final DateFormat _timeFormat = DateFormat('h:mm a');
final DateFormat _monthDayFormat = DateFormat('d MMM');
final DateFormat _monthShortFormat = DateFormat('MMM');

double roundMoney(double value) => (value * 100).roundToDouble() / 100;

String formatMoney(double value, String symbol) {
  return '$symbol ${_moneyFormat.format(value)}';
}

String formatCompactMoney(double value, String symbol) {
  if (value >= 1000000) {
    return '$symbol ${(value / 1000000).toStringAsFixed(1)}m';
  }
  if (value >= 1000) {
    return '$symbol ${(value / 1000).toStringAsFixed(1)}k';
  }
  return formatMoney(value, symbol);
}

String formatDay(DateTime date) => _dayFormat.format(date);
String formatShortDay(DateTime date) => _shortDayFormat.format(date);
String formatDateTime(DateTime date) => _dateTimeFormat.format(date);
String formatTime(DateTime date) => _timeFormat.format(date);
String formatMonthDay(DateTime date) => _monthDayFormat.format(date);
String formatMonthShort(DateTime date) => _monthShortFormat.format(date);

bool isSameDay(DateTime a, DateTime b) {
  return a.year == b.year && a.month == b.month && a.day == b.day;
}

DateTime startOfDay(DateTime date) => DateTime(date.year, date.month, date.day);

DateTime endOfDay(DateTime date) {
  return DateTime(date.year, date.month, date.day, 23, 59, 59, 999);
}

String firstLetterOf(String value) {
  final trimmed = value.trim();
  if (trimmed.isEmpty) return '?';
  return String.fromCharCode(trimmed.runes.first).toUpperCase();
}

String initialsOf(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.isEmpty || parts.first.isEmpty) return '?';
  if (parts.length == 1) return firstLetterOf(parts.first);
  return '${firstLetterOf(parts.first)}${firstLetterOf(parts.last)}'
      .toUpperCase();
}
