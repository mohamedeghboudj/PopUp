import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:popup/core/connected/rental_api.dart';
import 'package:popup/features/account/connected_app.dart';

import '../test/support/account_fakes.dart';
import '../test/support/connected_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'two simulated identities use real Android storage without sharing private routes',
    (t) async {
      final identity = FakeIdentity();
      final renter = FixtureApi(Account('test-renter', [Workspace.renter], []));
      final host = FixtureApi(Account('test-host', [Workspace.host], ['cafe']));
      final row = await renter.submit(
        BookingDraft.create(
          listingId: 'cafe',
          startDay: '2099-01-01',
          endDay: '2099-01-02',
          activity: 'Studio تجهيز',
          dailyDzd: 6000,
        ),
      );
      host.rows.add(
        Booking.fromJson({
          ...row.toJson(),
          'expiresAt': '2099-01-01T08:00:00Z',
        }),
      );
      Future<void> waitFor(String text) async {
        for (var i = 0; i < 100; i++) {
          await t.pump(const Duration(milliseconds: 100));
          if (find.text(text).evaluate().isNotEmpty) return;
        }
        fail('Missing $text');
      }

      Future<void> tap(String text) async {
        final item = find.text(text).last;
        await t.ensureVisible(item);
        await t.pumpAndSettle();
        await t.tap(item);
        await t.pumpAndSettle();
      }

      await t.pumpWidget(
        ConnectedApp(
          identity: identity,
          preferences: MemoryPrefs(),
          apiFactory: (uid) => uid == 'test-host' ? host : renter,
        ),
      );
      await waitFor('Continue with Google');
      identity.emit('test-host');
      await waitFor('Incoming Requests');
      await tap('Incoming Requests');
      await waitFor('View request');
      await tap('View request');
      await tap('Accept request');
      await tap('Confirm');
      await waitFor('Accepted');
      expect(host.rows.single.status, BookingStatus.accepted);
      identity.emit(null);
      await waitFor('Continue with Google');
      expect(find.text('Studio تجهيز'), findsNothing);
      renter.rows[0] = Booking.fromJson({
        ...host.rows.single.toJson(),
        'arrival': 'Test reception',
      });
      identity.emit('test-renter');
      await waitFor('My Requests');
      await tap('My Requests');
      await waitFor('View request');
      await tap('View request');
      expect(find.text('Test reception'), findsOneWidget);
      identity.emit(null);
      await waitFor('Continue with Google');
      expect(find.text('Test reception'), findsNothing);
      await t.pumpWidget(const SizedBox());
    },
  );
}
