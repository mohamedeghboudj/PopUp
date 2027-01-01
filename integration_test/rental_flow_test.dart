import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:popup/app/popup_app.dart';
import 'package:popup/core/config/demo_config.dart';
import 'package:popup/core/database/rental_database.dart';
import 'package:popup/features/requests/data/sqlite_rental_request_store.dart';
import 'package:popup/features/requests/request_rules.dart';
import 'package:popup/shared/marketplace.dart';

import '../test/support/rental_walkthrough.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const rate = int.fromEnvironment('POPUP_EXPECT_CAFE_DZD', defaultValue: 6000);
  for (final (action, status) in [
    ('Accept', RequestStatus.accepted),
    ('Decline', RequestStatus.declined),
  ]) {
    testWidgets('rental from Explore persists as ${status.name} in SQLite', (
      tester,
    ) async {
      await tester.pumpWidget(const SizedBox.shrink());
      final database = RentalDatabase(
        databaseName: 'popup_rental_flow_test.db',
      );
      addTearDown(database.close);
      final db = await database.open();
      await db.delete(RentalDatabase.tableName);
      final store = SqliteRentalRequestStore(database);
      await tester.pumpWidget(PopUpApp(store: store));
      if (catalogApiBaseUrl.isNotEmpty) {
        final refresh = find.text('Refresh listings');
        for (
          var attempt = 0;
          attempt < 100 && refresh.evaluate().isEmpty;
          attempt++
        ) {
          await tester.pump(const Duration(milliseconds: 100));
        }
        expect(
          refresh,
          findsOneWidget,
          reason: 'The connected walkthrough requires a successful HTTP catalogue read.',
        );
      }
      final label = action == 'Accept' ? 'Accepted' : 'Declined';
      final subtotal = 2 * rate;
      final total = subtotal + (subtotal + 5) ~/ 10;
      await exerciseRental(
        tester,
        action: action,
        status: label,
        expectedTotal: formatDzd(total),
      );

      await database.close();
      final saved = (await store.load()).single;
      expect(saved.listing.id, 'cafe');
      expect(saved.listing.dailyDzd, rate);
      expect(saved.activity, 'Candle workshop');
      expect(saved.status, status);
      expect(quoteFor(saved.listing, saved.start, saved.end).totalDzd, total);
    });
  }
}
