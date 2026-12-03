import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:popup/features/host/host_page.dart';
import 'package:popup/shared/marketplace.dart';

final day = DateTime(2030, 6, 11);
const candles = 'Display handmade candles';

Future<MarketplaceCubit> pump(
  WidgetTester tester, {
  void Function(MarketplaceCubit)? seed,
}) async {
  final cubit = MarketplaceCubit();
  addTearDown(cubit.close);
  seed?.call(cubit);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: const MaterialApp(home: Scaffold(body: HostPage())),
    ),
  );
  return cubit;
}

void seedCafe(MarketplaceCubit c) =>
    c.request(demoListings.first, start: day, end: day, activity: candles);

RequestStatus statusOf(MarketplaceCubit c, String id) =>
    c.state.firstWhere((r) => r.listing.id == id).status;

void main() {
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
      seed: (c) {
        c.request(a, start: day, end: day, activity: candles);
        c.request(b, start: day, end: day, activity: 'Run a workshop');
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
      seed: (c) {
        seedCafe(c);
        c.decide(id, RequestStatus.declined);
      },
    );
    expect(find.text('Declined'), findsOneWidget);
    expect(find.byKey(ValueKey('host-accept-$id')), findsNothing);
    expect(find.byKey(ValueKey('host-decline-$id')), findsNothing);
  });
}
