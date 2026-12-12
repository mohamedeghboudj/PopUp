import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/features/host/host_page.dart';
import 'package:popup/shared/marketplace.dart';

import '../support/fake_rental_request_store.dart';

final day = DateTime(2030, 6, 11);
const candles = 'Display handmade candles';

Future<MarketplaceCubit> pump(
  WidgetTester tester, {
  Future<void> Function(MarketplaceCubit)? seed,
}) async {
  final cubit = MarketplaceCubit(FakeRentalRequestStore());
  addTearDown(cubit.close);
  await cubit.load();
  await seed?.call(cubit);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: const MaterialApp(home: Scaffold(body: HostPage())),
    ),
  );
  return cubit;
}

Future<void> seedCafe(MarketplaceCubit c) =>
    c.request(demoListings.first, start: day, end: day, activity: candles);

RequestStatus statusOf(MarketplaceCubit c, String id) =>
    c.state.requests.firstWhere((r) => r.listing.id == id).status;

void main() {
  testWidgets(
    'compact phone with enlarged text can dismiss and confirm a decision',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final cubit = await pump(tester, seed: seedCafe);
      final button = find.byKey(const ValueKey('host-decline-cafe'));
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(find.text('Decline request?'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(statusOf(cubit, 'cafe'), RequestStatus.pending);
      await tester.tap(button);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('host-confirm')));
      await tester.pumpAndSettle();
      expect(statusOf(cubit, 'cafe'), RequestStatus.declined);
      await tester.drag(find.byType(ListView), const Offset(0, 500));
      await tester.pumpAndSettle();
      expect(find.text('Past decisions'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('empty inbox explains the demo', (tester) async {
    await pump(tester);
    expect(find.textContaining('No requests yet'), findsOneWidget);
  });

  testWidgets('pending card shows details and controls', (tester) async {
    final id = demoListings.first.id;
    await pump(tester, seed: seedCafe);
    expect(find.text(candles), findsOneWidget);
    expect(find.textContaining(demoListings.first.name), findsWidgets);
    expect(find.textContaining('11 Jun 2030'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.byKey(ValueKey('host-accept-$id')), findsOneWidget);
    expect(find.byKey(ValueKey('host-decline-$id')), findsOneWidget);
  });

  testWidgets('cancel leaves request pending', (tester) async {
    final id = demoListings.first.id;
    final cubit = await pump(tester, seed: seedCafe);
    await tester.tap(find.byKey(ValueKey('host-accept-$id')));
    await tester.pumpAndSettle();
    expect(find.text('Accept request?'), findsOneWidget);
    expect(statusOf(cubit, id), RequestStatus.pending);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(statusOf(cubit, id), RequestStatus.pending);
    expect(find.byKey(ValueKey('host-accept-$id')), findsOneWidget);
  });

  testWidgets('confirm accept', (tester) async {
    final id = demoListings.first.id;
    final cubit = await pump(tester, seed: seedCafe);
    await tester.tap(find.byKey(ValueKey('host-accept-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('host-confirm')));
    await tester.pumpAndSettle();
    expect(statusOf(cubit, id), RequestStatus.accepted);
    expect(find.text('Accepted'), findsOneWidget);
    expect(find.byKey(ValueKey('host-accept-$id')), findsNothing);
    expect(find.byKey(ValueKey('host-decline-$id')), findsNothing);
    expect(find.text(candles), findsOneWidget);
  });

  testWidgets('confirm decline', (tester) async {
    final id = demoListings.first.id;
    final cubit = await pump(tester, seed: seedCafe);
    await tester.tap(find.byKey(ValueKey('host-decline-$id')));
    await tester.pumpAndSettle();
    expect(find.text('Decline request?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('host-confirm')));
    await tester.pumpAndSettle();
    expect(statusOf(cubit, id), RequestStatus.declined);
    expect(find.text('Declined'), findsOneWidget);
    expect(find.byKey(ValueKey('host-accept-$id')), findsNothing);
    expect(find.byKey(ValueKey('host-decline-$id')), findsNothing);
  });

  testWidgets('cancel leaves a decline pending too', (tester) async {
    final id = demoListings.first.id;
    final cubit = await pump(tester, seed: seedCafe);
    await tester.tap(find.byKey(ValueKey('host-decline-$id')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(statusOf(cubit, id), RequestStatus.pending);
  });

  testWidgets('deciding one request leaves the other pending', (tester) async {
    final a = demoListings.first, b = demoListings.last;
    final cubit = await pump(
      tester,
      seed: (c) async {
        await c.request(a, start: day, end: day, activity: candles);
        await c.request(b, start: day, end: day, activity: 'Run a workshop');
      },
    );
    await tester.tap(find.byKey(ValueKey('host-accept-${a.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('host-confirm')));
    await tester.pumpAndSettle();
    expect(statusOf(cubit, a.id), RequestStatus.accepted);
    expect(statusOf(cubit, b.id), RequestStatus.pending);
    expect(find.byKey(ValueKey('host-accept-${b.id}')), findsOneWidget);
  });

  testWidgets('already-decided request renders terminal state', (tester) async {
    final id = demoListings.first.id;
    await pump(
      tester,
      seed: (c) async {
        await seedCafe(c);
        await c.decide(id, RequestStatus.declined);
      },
    );
    expect(find.text('Declined'), findsOneWidget);
    expect(find.byKey(ValueKey('host-accept-$id')), findsNothing);
    expect(find.byKey(ValueKey('host-decline-$id')), findsNothing);
  });

  for (final failRefresh in [false, true]) {
    testWidgets(
      failRefresh
          ? 'host can retry a failed conflict refresh without resending a decision'
          : 'stale decision conflict reloads and shows Declined',
      (tester) async {
        final store = FakeRentalRequestStore([
          RentalRequest(
            demoListings.first,
            RequestStatus.pending,
            day,
            day,
            candles,
          ),
        ]);
        final cubit = MarketplaceCubit(store);
        addTearDown(cubit.close);
        await cubit.load();

        await tester.pumpWidget(
          BlocProvider.value(
            value: cubit,
            child: const MaterialApp(home: Scaffold(body: HostPage())),
          ),
        );

        final id = demoListings.first.id;
        await store.decide(id, RequestStatus.declined);
        store.failOnLoad = failRefresh;

        await tester.tap(find.byKey(ValueKey('host-accept-$id')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('host-confirm')));
        await tester.pumpAndSettle();

        expect(find.text('Accept request?'), findsNothing);
        if (failRefresh) {
          expect(
            find.text('Could not refresh saved requests.'),
            findsOneWidget,
          );
          expect(find.byKey(ValueKey('host-accept-$id')), findsNothing);
          expect(find.byKey(ValueKey('host-decline-$id')), findsNothing);
          store.failOnLoad = false;
          store.failOnDecide = true;
          await tester.tap(find.text('Retry'));
          await tester.pumpAndSettle();
          expect(cubit.state.phase, RentalPhase.ready);
        }
        expect(find.text('Declined'), findsOneWidget);
        expect(find.byKey(ValueKey('host-accept-$id')), findsNothing);
        expect(find.byKey(ValueKey('host-decline-$id')), findsNothing);
      },
    );
  }
}
