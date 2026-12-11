import 'package:flutter/material.dart' show DateTimeRange;

import '../../shared/marketplace.dart';

/// Returns a local calendar date stripped to midnight.
DateTime toLocalDate(DateTime date) =>
    DateTime(date.year, date.month, date.day);

/// Returns [saved] normalized to local midnights if it still fits within
/// [firstDate]..[lastDate], or `null` if it falls out of bounds (e.g. overnight).
DateTimeRange? validInitialDateRange(
  DateTimeRange? saved, {
  required DateTime firstDate,
  required DateTime lastDate,
}) {
  if (saved == null) return null;
  final start = toLocalDate(saved.start);
  final end = toLocalDate(saved.end);
  final first = toLocalDate(firstDate);
  final last = toLocalDate(lastDate);
  if (start.isBefore(first) || end.isAfter(last) || end.isBefore(start)) {
    return null;
  }
  return DateTimeRange(start: start, end: end);
}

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

/// Formats a calendar date as `YYYY-MM-DD`.
String formatIsoDate(DateTime date) {
  final d = toLocalDate(date);
  final month = d.month.toString().padLeft(2, '0');
  final day = d.day.toString().padLeft(2, '0');
  return '${d.year}-$month-$day';
}

/// Parses a strict `YYYY-MM-DD` string into a local calendar midnight date.
DateTime? parseIsoDate(String value) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value);
  if (match == null) return null;
  final year = int.parse(match.group(1)!);
  final month = int.parse(match.group(2)!);
  final day = int.parse(match.group(3)!);
  final parsed = DateTime(year, month, day);
  if (parsed.year != year || parsed.month != month || parsed.day != day) {
    return null;
  }
  return parsed;
}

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
