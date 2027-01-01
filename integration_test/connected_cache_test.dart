import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:popup/core/connected/rental_api.dart';
import 'package:popup/features/marketplace/connected/booking_cache.dart';
import 'package:popup/features/account/account_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../test/support/connected_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'SQLite survives restart, rejects partial replacement and isolates each role, user and outbox',
    (tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      final path = 'test-snapshots-${DateTime.now().microsecondsSinceEpoch}.db';
      var cache = BookingCache(path);
      addTearDown(() async {
        await cache.close();
        await deleteDatabase(path);
      });
      const renter = Workspace.renter;
      const host = Workspace.host;
      final api = FixtureApi(Account('alice', [renter, host], []));
      final draft = BookingDraft.create(
        listingId: 'cafe',
        startDay: '2027-04-02',
        endDay: '2027-04-03',
        activity: 'ورشة Paper',
        dailyDzd: 6000,
      );
      final row = await api.submit(draft);
      final accepted = Booking.fromJson({
        ...row.toJson(),
        'status': 'accepted',
        'arrival': 'sensitive',
      });
      await cache.replace('alice', renter, [accepted]);
      await cache.replace('alice', host, [row]);
      await cache.remember('alice', draft);
      await cache.close();
      cache = BookingCache(path);
      final saved = (await cache.read('alice', renter)).single;
      expect(saved.arrival, isNull);
      expect(saved.status, BookingStatus.accepted);
      expect(saved.totalDzd, 13200);
      expect(saved.draft.activity, 'ورشة Paper');
      expect(
        (await cache.read('alice', host)).single.status,
        BookingStatus.pending,
      );
      expect(await cache.read('bob', renter), isEmpty);
      expect(await cache.pending('bob'), isEmpty);
      expect((await cache.pending('alice')).single.toJson(), draft.toJson());
      await expectLater(
        cache.replace('alice', renter, [row, row]),
        throwsA(isA<DatabaseException>()),
      );
      expect(
        (await cache.read('alice', renter)).single.status,
        BookingStatus.accepted,
      );
      await cache.forget('alice', draft.id);
      expect(await cache.pending('alice'), isEmpty);
    },
  );
  testWidgets(
    'real Android preferences reload language and forget only the signed-out workspace',
    (tester) async {
      final prefs = AccountPreferences();
      final before = await prefs.language();
      addTearDown(() async {
        await prefs.setLanguage(before);
        await prefs.clear('test-one');
        await prefs.clear('test-two');
      });
      await prefs.setLanguage('ar');
      await prefs.remember('test-one', Workspace.renter);
      await prefs.remember('test-two', Workspace.host);
      final reopened = AccountPreferences();
      expect(await reopened.language(), 'ar');
      await reopened.clear('test-one');
      expect(await reopened.last('test-one'), isNull);
      expect(await reopened.last('test-two'), Workspace.host);
    },
  );
}
