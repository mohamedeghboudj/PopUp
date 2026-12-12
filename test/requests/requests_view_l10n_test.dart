import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/features/requests/requests_view.dart';
import 'package:popup/l10n/generated/app_localizations.dart';
import 'package:popup/shared/marketplace.dart';

Widget app(Locale locale, List<RentalRequest> requests) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: RequestsView(requests: requests)),
);

RentalRequest req(String id, String name, RequestStatus s, int days) =>
    RentalRequest(
      Listing(id, name, 'Hydra', 6000),
      s,
      DateTime(2030, 6, 11),
      DateTime(2030, 6, 10 + days),
      'Display handmade candles',
    );

void main() {
  testWidgets('English empty state', (tester) async {
    await tester.pumpWidget(app(const Locale('en'), const []));
    expect(find.text('No requests yet'), findsOneWidget);
  });

  testWidgets('Arabic empty state is RTL and translated', (tester) async {
    await tester.pumpWidget(app(const Locale('ar'), const []));
    expect(find.text('No requests yet'), findsNothing);
    expect(
      Directionality.of(tester.element(find.byType(RequestsView))),
      TextDirection.rtl,
    );
  });

  testWidgets('English rows show status, duration and total', (tester) async {
    await tester.pumpWidget(
      app(const Locale('en'), [
        req('a', 'Seed A', RequestStatus.pending, 2),
        req('b', 'Seed B', RequestStatus.accepted, 1),
        req('c', 'Seed C', RequestStatus.declined, 3),
      ]),
    );
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Declined'), findsOneWidget);
    expect(find.textContaining('2 days'), findsOneWidget);
    expect(find.textContaining('1 day'), findsWidgets);
    expect(find.textContaining('13,200 DZD'), findsOneWidget);
    // renter text and listing names stay untouched
    expect(find.text('Seed A'), findsOneWidget);
    expect(find.text('Display handmade candles'), findsNWidgets(3));
  });

  testWidgets('Arabic plurals for one, two and several days', (tester) async {
    await tester.pumpWidget(
      app(const Locale('ar'), [
        req('a', 'Seed A', RequestStatus.pending, 1),
        req('b', 'Seed B', RequestStatus.accepted, 2),
        req('c', 'Seed C', RequestStatus.declined, 3),
      ]),
    );
    expect(find.textContaining('يوم واحد'), findsOneWidget);
    expect(find.textContaining('يومان'), findsOneWidget);
    expect(find.textContaining('أيام'), findsOneWidget);
    expect(find.text('Seed A'), findsOneWidget);
    expect(find.text('Display handmade candles'), findsNWidgets(3));
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets('no overflow at 320px and 200% text (${locale.languageCode})', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpWidget(
        app(locale, [
          req('a', 'Seed A', RequestStatus.pending, 2),
          req('b', 'Seed B', RequestStatus.accepted, 1),
        ]),
      );
      final context = tester.element(find.byType(RequestsView));
      expect(MediaQuery.textScalerOf(context).scale(10), 20);
      expect(tester.takeException(), isNull);
    });
  }
}
