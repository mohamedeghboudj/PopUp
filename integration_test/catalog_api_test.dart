import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:popup/app/popup_app.dart';
import 'package:popup/core/config/demo_config.dart';
import 'package:popup/features/requests/request_action.dart';
import 'package:popup/features/requests/request_rules.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  const expected = int.fromEnvironment('POPUP_EXPECT_CAFE_DZD');
  testWidgets('USB backend rate reaches Explore, details and rental quote', (
    tester,
  ) async {
    await tester.pumpWidget(const PopUpApp());
    final refresh = find.text('Refresh listings');
    for (
      var attempt = 0;
      attempt < 40 && refresh.evaluate().isEmpty;
      attempt++
    ) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(
      refresh,
      findsOneWidget,
      reason: 'Expected successful HTTP inventory',
    );
    expect(find.text('${formatDzd(expected)} / day'), findsWidgets);
    await tester.tap(find.text('The café corner'));
    await tester.pumpAndSettle();
    final listing = tester
        .widget<RequestAction>(find.byType(RequestAction))
        .listing;
    expect(listing.dailyDzd, expected);
    final quote = quoteFor(listing, DateTime(2027, 1, 1), DateTime(2027, 1, 2));
    expect(quote.totalDzd, expected * 2 + (expected * 2 + 5) ~/ 10);
  }, skip: catalogApiBaseUrl.isEmpty || expected <= 0);
}
