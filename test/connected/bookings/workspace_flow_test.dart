import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/core/connected/rental_api.dart';
import 'package:popup/features/marketplace/rental_workspace.dart';
import 'package:popup/l10n/generated/app_localizations.dart';

import '../../support/connected_fixture.dart';
import 'booking_cubit_test.dart' show MemoryCache;

Future<void> tapLabel(WidgetTester tester, String label) async {
  final target = find.text(label).last;
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> selectDates(WidgetTester t, int duration) async {
  await t.tap(find.byIcon(Icons.calendar_today_outlined));
  await t.pumpAndSettle();
  await t.tap(find.byIcon(Icons.edit_outlined));
  await t.pumpAndSettle();
  final picker = find.byType(DateRangePickerDialog);
  final fields = find.descendant(of: picker, matching: find.byType(TextField));
  final l = MaterialLocalizations.of(t.element(picker));
  final now = DateTime.now();
  final start = DateTime(now.year, now.month, now.day + 3);
  await t.enterText(fields.first, l.formatCompactDate(start));
  await t.enterText(
    fields.last,
    l.formatCompactDate(
      DateTime(start.year, start.month, start.day + duration - 1),
    ),
  );
  await t.tap(find.text(l.okButtonLabel));
  await t.pumpAndSettle();
}

Future<void> mount(
  WidgetTester t,
  FixtureApi api, {
  int tab = 1,
  MemoryCache? cache,
  String lang = 'en',
}) async {
  final account = api.account;
  await t.pumpWidget(
    MaterialApp(
      key: ValueKey(account.uid),
      locale: Locale(lang),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: RentalWorkspace(
          account: account,
          workspace: account.roles.first,
          api: api,
          tab: tab,
          cache: cache ?? MemoryCache(),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<Booking> sample() async {
  final generated = await FixtureApi(Account('a', [Workspace.renter], []))
      .submit(
        BookingDraft.create(
          listingId: 'cafe',
          startDay: '2099-01-02',
          endDay: '2099-01-03',
          activity: 'Studio ورشة',
          dailyDzd: 6000,
        ),
      );
  return Booking.fromJson({
    ...generated.toJson(),
    'expiresAt': '2099-01-02T08:00:00Z',
  });
}

void main() {
  final renter = Account('r', [Workspace.renter], []);
  final host = Account('h', [Workspace.host], ['cafe']);
  testWidgets(
    'opens details, validates range, quotes and submits the original draft after timeout',
    (t) async {
      final api = FixtureApi(renter);
      final cache = MemoryCache();
      await mount(t, api, tab: 0, cache: cache);
      await tapLabel(t, 'The café corner');
      await tapLabel(t, 'Request rental');
      await tapLabel(t, 'Send request');
      expect(api.rows, isEmpty);
      await selectDates(t, 15);
      await t.enterText(find.byType(TextFormField), 'Studio ورشة');
      await tapLabel(t, 'Send request');
      expect(api.rows, isEmpty);
      await selectDates(t, 2);
      expect(find.text('13,200 DZD'), findsOneWidget);
      api.failure = const ApiFailure('timeout');
      await tapLabel(t, 'Send request');
      final id = cache.drafts.keys.single;
      api.failure = null;
      await tapLabel(t, 'Retry');
      expect(find.text('Request sent'), findsOneWidget);
      expect(api.rows.single.id, id);
      expect(cache.drafts, isEmpty);
    },
  );
  for (final decision in HostDecision.values) {
    testWidgets('host sees owned listings and confirms ${decision.name}', (
      t,
    ) async {
      final row = await sample();
      final api = FixtureApi(host, rows: [row]);
      await mount(t, api, tab: 0);
      expect(find.text('Portable projector'), findsNothing);
      await mount(t, api);
      await tapLabel(t, 'View request');
      final label = decision == HostDecision.accepted
          ? 'Accept request'
          : 'Decline request';
      await tapLabel(t, label);
      await tapLabel(t, 'Go back');
      expect(api.rows.single.status, BookingStatus.pending);
      await tapLabel(t, label);
      await tapLabel(t, 'Confirm');
      expect(api.rows.single.status.name, decision.name);
      expect(find.text('13,200 DZD'), findsOneWidget);
      expect(find.text('Accept request'), findsNothing);
    });
  }
  testWidgets('arrival disappears after cancellation and on user change', (
    t,
  ) async {
    final row = Booking.fromJson({
      ...(await sample()).toJson(),
      'arrival': 'Private gate',
      'status': 'accepted',
    });
    final api = FixtureApi(renter, rows: [row]);
    await mount(t, api);
    await tapLabel(t, 'View request');
    expect(find.text('Private gate'), findsOneWidget);
    await tapLabel(t, 'Cancel request');
    await tapLabel(t, 'Confirm');
    expect(find.text('Private gate'), findsNothing);
    expect(api.rows.single.status, BookingStatus.cancelled);
    await t.pageBack();
    await t.pumpAndSettle();
    await tapLabel(t, 'History');
    expect(find.text('Cancelled'), findsOneWidget);
    await mount(t, FixtureApi(host));
    expect(find.text('Studio ورشة'), findsNothing);
  });
  testWidgets(
    'Arabic inbox works at large scale and offline decisions stay disabled',
    (t) async {
      t.view.physicalSize = const Size(320, 740);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.view.reset);
      addTearDown(t.platformDispatcher.clearAllTestValues);
      final cache = MemoryCache()..rows = [await sample()];
      final api = FixtureApi(host)..failure = const ApiFailure('timeout');
      await mount(t, api, lang: 'ar', cache: cache);
      expect(
        Directionality.of(t.element(find.text('الحالية'))),
        TextDirection.rtl,
      );
      await t.scrollUntilVisible(find.text('عرض الطلب'), 280);
      await tapLabel(t, 'عرض الطلب');
      expect(find.text('قبول الطلب'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
}
