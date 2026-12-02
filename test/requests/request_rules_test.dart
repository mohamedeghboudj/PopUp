import 'package:flutter/material.dart' show DateTimeRange;
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/features/requests/request_rules.dart';
import 'package:popup/shared/marketplace.dart';

void main() {
  final today = DateTime(2026, 12, 1);

  group('validateActivity', () {
    test('rejects null, empty, and whitespace-only values', () {
      expect(validateActivity(null), isNotNull);
      expect(validateActivity(''), isNotNull);
      expect(validateActivity('   \t\n  '), isNotNull);
    });

    test('accepts non-empty activity text', () {
      expect(validateActivity('Candle pop-up'), isNull);
      expect(validateActivity('  Workshop  '), isNull);
    });
  });

  group('validateRentalDates', () {
    test('rejects null start or end date', () {
      expect(validateRentalDates(null, null, today: today), isNotNull);
      expect(validateRentalDates(today, null, today: today), isNotNull);
      expect(validateRentalDates(null, today, today: today), isNotNull);
    });

    test('rejects start date before today (yesterday)', () {
      final yesterday = DateTime(2026, 11, 30);
      expect(validateRentalDates(yesterday, today, today: today), isNotNull);
    });

    test('rejects reversed dates (end before start)', () {
      final start = DateTime(2026, 12, 5);
      final end = DateTime(2026, 12, 3);
      expect(validateRentalDates(start, end, today: today), isNotNull);
    });

    test('accepts today and same-day rental', () {
      expect(validateRentalDates(today, today, today: today), isNull);
    });

    test('accepts multi-day range across month boundary', () {
      final start = DateTime(2026, 12, 30);
      final end = DateTime(2027, 1, 2);
      expect(validateRentalDates(start, end, today: today), isNull);
    });
  });

  group('rentalDays', () {
    test('returns 1 for same-day rental', () {
      expect(rentalDays(today, today), 1);
    });

    test('counts inclusive days across month boundary', () {
      final start = DateTime(2026, 11, 29);
      final end = DateTime(2026, 12, 2);
      expect(rentalDays(start, end), 4);
    });
  });

  group('quoteFor', () {
    test('computes exact two-day quote for cafe (6,000 DZD/day)', () {
      final cafe = demoListings.firstWhere((l) => l.id == 'cafe');
      final quote = quoteFor(
        cafe,
        DateTime(2026, 12, 3),
        DateTime(2026, 12, 4),
      );
      expect(quote.days, 2);
      expect(quote.subtotalDzd, 12000);
      expect(quote.feeDzd, 1200);
      expect(quote.totalDzd, 13200);
    });

    test('computes exact one-day quote for projector (2,000 DZD/day)', () {
      final projector = demoListings.firstWhere((l) => l.id == 'projector');
      final quote = quoteFor(
        projector,
        DateTime(2026, 12, 3),
        DateTime(2026, 12, 3),
      );
      expect(quote.days, 1);
      expect(quote.subtotalDzd, 2000);
      expect(quote.feeDzd, 200);
      expect(quote.totalDzd, 2200);
    });
  });

  group('validInitialDateRange', () {
    test('drops saved range when start falls before rolled-over firstDate', () {
      final dec1 = DateTime(2026, 12, 1);
      final dec2 = DateTime(2026, 12, 2);
      final saved = DateTimeRange(start: dec1, end: dec2);

      expect(
        validInitialDateRange(
          saved,
          firstDate: dec1,
          lastDate: DateTime(2027, 12, 1),
        ),
        saved,
      );
      expect(
        validInitialDateRange(
          saved,
          firstDate: dec2,
          lastDate: DateTime(2027, 12, 2),
        ),
        isNull,
      );
    });
  });
}
