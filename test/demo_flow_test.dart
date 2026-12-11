import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/app/popup_app.dart';

import 'support/fake_rental_request_store.dart';

void main() {
  for (final (action, status) in [
    ('Accept', 'Accepted'),
    ('Decline', 'Declined'),
  ]) {
    testWidgets('renter sees ${status.toLowerCase()} after host confirmation', (
      tester,
    ) async {
      await tester.pumpWidget(PopUpApp(store: FakeRentalRequestStore()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('The café corner'));
      await tester.pumpAndSettle();
      final open = find.byKey(const ValueKey('request-open'));
      await tester.ensureVisible(open);
      await tester.tap(open);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('request-dates')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      final picker = find.byType(DateRangePickerDialog);
      final fields = find.descendant(
        of: picker,
        matching: find.byType(TextField),
      );
      final locale = MaterialLocalizations.of(tester.element(picker));
      final now = DateTime.now();
      final first = DateTime(now.year, now.month, now.day + 1);
      final last = DateTime(first.year, first.month, first.day + 1);
      await tester.enterText(fields.at(0), locale.formatCompactDate(first));
      await tester.enterText(fields.at(1), locale.formatCompactDate(last));
      await tester.tap(find.text(locale.okButtonLabel));
      await tester.pumpAndSettle();
      expect(find.text('13,200 DZD'), findsOneWidget);
      await tester.enterText(
        find.byKey(const ValueKey('request-activity')),
        'Candle workshop',
      );
      await tester.tap(find.byKey(const ValueKey('request-submit')));
      await tester.pumpAndSettle();
      expect(find.text('Request recorded'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.storefront));
      await tester.pumpAndSettle();
      final decision = find.byKey(
        ValueKey('host-${action.toLowerCase()}-cafe'),
      );
      await tester.ensureVisible(decision);
      await tester.tap(decision);
      await tester.pumpAndSettle();
      expect(find.text('$action request?'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('host-confirm')));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.event_note));
      await tester.pumpAndSettle();
      expect(find.text(status), findsOneWidget);
      expect(find.text('Candle workshop'), findsOneWidget);
      expect(find.text('13,200 DZD estimated total'), findsOneWidget);
    });
  }
}
