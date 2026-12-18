import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/core/connected/rental_api.dart';
import 'package:popup/features/marketplace/rental_workspace.dart';

import '../support/connected_fixture.dart';

void main() {
  testWidgets('a saved host preference cannot open a renter-only account', (
    tester,
  ) async {
    final account = Account('renter', [Workspace.renter], []);
    await tester.pumpWidget(
      MaterialApp(
        home: RentalWorkspace(
          account: account,
          workspace: Workspace.host,
          api: FixtureApi(account),
          tab: 1,
        ),
      ),
    );
    expect(find.text('Incoming Requests'), findsNothing);
  });
  test(
    'shared fixture supports a whole trip and a recoverable API failure',
    () async {
      final api = FixtureApi(Account('alice', [Workspace.renter], []));
      final draft = BookingDraft.create(
        listingId: 'cafe',
        startDay: '2027-01-02',
        endDay: '2027-01-03',
        activity: 'Workshop',
        dailyDzd: 6000,
      );
      final row = await api.submit(draft);
      expect(Booking.fromJson(row.toJson()).id, draft.id);
      expect(row.totalDzd, 13200);
      await api.decide(row.id, HostDecision.accepted);
      expect(
        (await api.inbox(Workspace.renter)).single.status,
        BookingStatus.accepted,
      );
      api.failure = const ApiFailure('timeout');
      await expectLater(api.me(), throwsA(isA<ApiFailure>()));
      api.failure = null;
      expect((await api.cancel(row.id)).status, BookingStatus.cancelled);
    },
  );
}
