import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/features/requests/requests_page.dart';
import 'package:popup/shared/marketplace.dart';
import 'package:popup/l10n/generated/app_localizations.dart';

import '../support/fake_rental_request_store.dart';

Widget _mountRequestsPage(MarketplaceCubit cubit) => BlocProvider.value(
  value: cubit,
  child: MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const Scaffold(body: RequestsPage()),
  ),
);
void main() {
  final cafe = demoListings.firstWhere((l) => l.id == 'cafe');
  final projector = demoListings.firstWhere((l) => l.id == 'projector');

  testWidgets('shows loading before empty inbox while restoring', (
    tester,
  ) async {
    final gate = Completer<void>();
    final store = FakeRentalRequestStore()..gate = gate;
    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);
    final loadFuture = cubit.load();

    await tester.pumpWidget(_mountRequestsPage(cubit));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('No requests yet'), findsNothing);

    gate.complete();
    store.gate = null;
    await loadFuture;
    await tester.pumpAndSettle();

    expect(find.text('No requests yet'), findsOneWidget);
  });

  testWidgets('shows retry on load failure and recovers when retried', (
    tester,
  ) async {
    final store = FakeRentalRequestStore()..failOnLoad = true;
    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(_mountRequestsPage(cubit));
    expect(find.byKey(const ValueKey('requests-retry')), findsOneWidget);

    store.failOnLoad = false;
    await tester.tap(find.byKey(const ValueKey('requests-retry')));
    await tester.pumpAndSettle();

    expect(find.text('No requests yet'), findsOneWidget);
  });

  testWidgets('updates reactively on pending to accepted and declined', (
    tester,
  ) async {
    final cubit = MarketplaceCubit(FakeRentalRequestStore());
    addTearDown(cubit.close);
    await cubit.load();

    final start = DateTime(2026, 12, 3);
    final end = DateTime(2026, 12, 4);
    await cubit.request(
      cafe,
      start: start,
      end: end,
      activity: 'Candle pop-up',
    );
    await cubit.request(
      projector,
      start: start,
      end: start,
      activity: 'Workshop',
    );

    await tester.pumpWidget(_mountRequestsPage(cubit));
    await tester.pumpAndSettle();

    expect(find.text(cafe.name), findsOneWidget);
    expect(find.text(projector.name), findsOneWidget);
    expect(find.text('Candle pop-up'), findsOneWidget);
    expect(find.text('Workshop'), findsOneWidget);
    expect(find.text('Pending'), findsNWidgets(2));

    await cubit.decide(cafe.id, RequestStatus.accepted);
    await tester.pumpAndSettle();

    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);

    await cubit.decide(projector.id, RequestStatus.declined);
    await tester.pumpAndSettle();

    expect(find.text('Accepted'), findsOneWidget);
    expect(find.text('Declined'), findsOneWidget);
    expect(find.text('Pending'), findsNothing);
  });
}
