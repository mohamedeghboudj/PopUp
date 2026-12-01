import '../../shared/marketplace.dart';

/// Returns a local calendar date stripped to midnight.
DateTime toLocalDate(DateTime date) =>
    DateTime(date.year, date.month, date.day);

DateTime _toUtcDate(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);

/// Validates the renter's planned activity description.
String? validateActivity(String? value) {
  if (value == null || value.trim().isEmpty) {
    return 'Describe your planned activity.';
  }
  return null;
}

/// Validates an inclusive rental date range against [today].
String? validateRentalDates(
  DateTime? start,
  DateTime? end, {
  required DateTime today,
}) {
  if (start == null || end == null) {
    return 'Select rental dates.';
  }
  final todayUtc = _toUtcDate(today);
  final startUtc = _toUtcDate(start);
  final endUtc = _toUtcDate(end);

  if (startUtc.isBefore(todayUtc)) {
    return 'Start date cannot be in the past.';
  }
  if (endUtc.isBefore(startUtc)) {
    return 'End date must be on or after start date.';
  }
  return null;
}

/// Returns the inclusive number of calendar days between [start] and [end].
///
/// Uses UTC midnights from local calendar parts so daylight-saving
/// transitions never distort the day count.
int rentalDays(DateTime start, DateTime end) {
  final startUtc = _toUtcDate(start);
  final endUtc = _toUtcDate(end);
  return endUtc.difference(startUtc).inDays + 1;
}

/// Computes the itemised integer DZD quote for a valid inclusive range.
({int days, int subtotalDzd, int feeDzd, int totalDzd}) quoteFor(
  Listing listing,
  DateTime start,
  DateTime end,
) {
  final days = rentalDays(start, end);
  final subtotalDzd = days * listing.dailyDzd;
  final feeDzd = subtotalDzd > 0 ? (subtotalDzd + 5) ~/ 10 : 0;
  final totalDzd = subtotalDzd + feeDzd;
  return (
    days: days,
    subtotalDzd: subtotalDzd,
    feeDzd: feeDzd,
    totalDzd: totalDzd,
  );
}

/// Formats an integer DZD amount with comma thousands separators.
String formatDzd(int amount) {
  final negative = amount < 0;
  final digits = amount.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write(',');
    }
    buffer.write(digits[i]);
  }
  return '${negative ? '-' : ''}$buffer DZD';
}

const _monthNames = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats a calendar date as `d MMM yyyy` (e.g. `1 Dec 2026`).
String formatShortDate(DateTime date) =>
    '${date.day} ${_monthNames[date.month - 1]} ${date.year}';

/// Formats an inclusive date range for display.
String formatDateRange(DateTime start, DateTime end) {
  final s = toLocalDate(start);
  final e = toLocalDate(end);
  if (s == e) {
    return formatShortDate(s);
  }
  return '${formatShortDate(s)} – ${formatShortDate(e)}';
}
