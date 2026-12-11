import 'package:flutter_test/flutter_test.dart';
import 'package:popup/app/popup_app.dart';

import 'support/fake_rental_request_store.dart';
import 'support/rental_walkthrough.dart';

void main() {
  for (final (action, status) in [
    ('Accept', 'Accepted'),
    ('Decline', 'Declined'),
  ]) {
    testWidgets('renter sees ${status.toLowerCase()} after host confirmation', (
      tester,
    ) async {
      await tester.pumpWidget(PopUpApp(store: FakeRentalRequestStore()));
      await exerciseRental(
        tester,
        action: action,
        status: status,
        expectedTotal: '13,200 DZD',
      );
    });
  }
}
