import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:popup/shared/marketplace.dart';

import 'support/fake_rental_request_store.dart';

void main() {
  final cafe = demoListings.firstWhere((l) => l.id == 'cafe');
  final projector = demoListings.firstWhere((l) => l.id == 'projector');
  final day1 = DateTime(2026, 12, 12);
  final day2 = DateTime(2026, 12, 13);

  test(
    'insert then reopen and reload preserves snapshot and Arabic/apostrophes',
    () async {
      final store = FakeRentalRequestStore();
      final firstCubit = MarketplaceCubit(store);
      addTearDown(firstCubit.close);

      expect(firstCubit.state.phase, RentalPhase.loading);
      final loaded = await firstCubit.load();
      expect(loaded.succeeded, isTrue);
      expect(firstCubit.state.phase, RentalPhase.ready);
      expect(firstCubit.state.requests, isEmpty);

      const activity = "L'atelier de bougies — ورشة شموع";
      final result = await firstCubit.request(
        cafe,
        start: day1,
        end: day2,
        activity: activity,
      );
      expect(result.succeeded, isTrue);
      expect(firstCubit.state.requests.single.status, RequestStatus.pending);

      final reopened = MarketplaceCubit(store);
      addTearDown(reopened.close);
      await reopened.load();
      expect(reopened.state.phase, RentalPhase.ready);
      expect(reopened.state.requests, hasLength(1));
      expect(reopened.state.requests.single.listing.id, cafe.id);
      expect(reopened.state.requests.single.activity, activity);
      expect(reopened.state.requests.single.start, day1);
      expect(reopened.state.requests.single.end, day2);
    },
  );

  test(
    'confirm decision then reopen and reload updates one listing only',
    () async {
      final store = FakeRentalRequestStore();
      final cubit = MarketplaceCubit(store);
      addTearDown(cubit.close);
      await cubit.load();

      await cubit.request(cafe, start: day1, end: day2, activity: 'Pop-up');
      await cubit.request(projector, start: day1, end: day1, activity: 'Pitch');

      final decision = await cubit.decide(cafe.id, RequestStatus.accepted);
      expect(decision.succeeded, isTrue);
      expect(
        cubit.state.requests.firstWhere((r) => r.listing.id == cafe.id).status,
        RequestStatus.accepted,
      );
      expect(
        cubit.state.requests
            .firstWhere((r) => r.listing.id == projector.id)
            .status,
        RequestStatus.pending,
      );

      final reopened = MarketplaceCubit(store);
      addTearDown(reopened.close);
      await reopened.load();
      expect(
        reopened.state.requests
            .firstWhere((r) => r.listing.id == cafe.id)
            .status,
        RequestStatus.accepted,
      );
      expect(
        reopened.state.requests
            .firstWhere((r) => r.listing.id == projector.id)
            .status,
        RequestStatus.pending,
      );
    },
  );

  test('duplicate insert and second decision are rejected', () async {
    final store = FakeRentalRequestStore();
    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);
    await cubit.load();

    expect((await cubit.request(cafe)).succeeded, isTrue);
    final duplicate = await cubit.request(cafe);
    expect(duplicate.succeeded, isFalse);
    expect(duplicate.failure, RentalFailure.duplicate);

    expect(
      (await cubit.decide(cafe.id, RequestStatus.accepted)).succeeded,
      isTrue,
    );
    final secondDecision = await cubit.decide(cafe.id, RequestStatus.declined);
    expect(secondDecision.succeeded, isFalse);
    expect(secondDecision.failure, RentalFailure.conflict);
    expect(cubit.state.requests.single.status, RequestStatus.accepted);
  });

  test('storage failure leaves previous committed state intact', () async {
    final store = FakeRentalRequestStore();
    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);
    await cubit.load();
    await cubit.request(cafe, start: day1, end: day1, activity: 'Initial');

    store.failOnInsert = true;
    final failedInsert = await cubit.request(
      projector,
      start: day1,
      end: day1,
      activity: 'Blocked',
    );
    expect(failedInsert.succeeded, isFalse);
    expect(failedInsert.failure, RentalFailure.storage);
    expect(cubit.state.phase, RentalPhase.ready);
    expect(cubit.state.requests, hasLength(1));
    expect(cubit.state.requests.single.listing.id, cafe.id);

    store.failOnDecide = true;
    final failedDecide = await cubit.decide(cafe.id, RequestStatus.accepted);
    expect(failedDecide.succeeded, isFalse);
    expect(failedDecide.failure, RentalFailure.storage);
    expect(cubit.state.requests.single.status, RequestStatus.pending);
  });

  test('serializes concurrent load and write commands', () async {
    final store = FakeRentalRequestStore();
    final gate = Completer<void>();
    store.gate = gate;

    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);

    final loadFuture = cubit.load();
    final writeFuture = cubit.request(
      cafe,
      start: day1,
      end: day1,
      activity: 'Serialized',
    );
    gate.complete();
    store.gate = null;

    await Future.wait([loadFuture, writeFuture]);
    expect(cubit.state.phase, RentalPhase.ready);
    expect(cubit.state.requests, hasLength(1));
  });

  test(
    'blocks writes until initial restore succeeds and recovers on retry',
    () async {
      final store = FakeRentalRequestStore([
        RentalRequest(cafe, RequestStatus.pending, day1, day1, 'Seeded cafe'),
      ])..failOnLoad = true;
      final cubit = MarketplaceCubit(store);
      addTearDown(cubit.close);

      final firstLoad = await cubit.load();
      expect(firstLoad.succeeded, isFalse);
      expect(cubit.state.phase, RentalPhase.failed);

      final blocked = await cubit.request(
        projector,
        start: day1,
        end: day1,
        activity: 'Blocked write',
      );
      expect(blocked.succeeded, isFalse);
      expect(cubit.state.phase, RentalPhase.failed);
      expect(store.snapshot, hasLength(1));

      store.failOnLoad = false;
      expect((await cubit.load()).succeeded, isTrue);
      expect(
        (await cubit.request(
          projector,
          start: day1,
          end: day1,
          activity: 'Allowed write',
        )).succeeded,
        isTrue,
      );

      expect(cubit.state.phase, RentalPhase.ready);
      expect(cubit.state.requests.map((r) => r.listing.id), [
        'cafe',
        'projector',
      ]);
    },
  );

  test('decision conflict reloads authoritative snapshot from store', () async {
    final store = FakeRentalRequestStore([
      RentalRequest(cafe, RequestStatus.pending, day1, day1, 'Seeded cafe'),
    ]);
    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);
    await cubit.load();

    await store.decide(cafe.id, RequestStatus.declined);

    final result = await cubit.decide(cafe.id, RequestStatus.accepted);
    expect(result.succeeded, isFalse);
    expect(result.failure, RentalFailure.conflict);
    expect(cubit.state.phase, RentalPhase.ready);
    expect(cubit.state.requests.single.status, RequestStatus.declined);
  });

  test(
    'blocks writes until initial restore succeeds and recovers on retry',
    () async {
      final store = FakeRentalRequestStore([
        RentalRequest(cafe, RequestStatus.pending, day1, day1, 'Seeded cafe'),
      ])..failOnLoad = true;
      final cubit = MarketplaceCubit(store);
      addTearDown(cubit.close);

      final firstLoad = await cubit.load();
      expect(firstLoad.succeeded, isFalse);
      expect(cubit.state.phase, RentalPhase.failed);

      final blocked = await cubit.request(
        projector,
        start: day1,
        end: day1,
        activity: 'Blocked write',
      );
      expect(blocked.succeeded, isFalse);
      expect(cubit.state.phase, RentalPhase.failed);
      expect(store.snapshot, hasLength(1));

      store.failOnLoad = false;
      expect((await cubit.load()).succeeded, isTrue);
      expect(
        (await cubit.request(
          projector,
          start: day1,
          end: day1,
          activity: 'Allowed write',
        )).succeeded,
        isTrue,
      );

      expect(cubit.state.phase, RentalPhase.ready);
      expect(cubit.state.requests.map((r) => r.listing.id), [
        'cafe',
        'projector',
      ]);
    },
  );

  test('decision conflict reloads authoritative snapshot from store', () async {
    final store = FakeRentalRequestStore([
      RentalRequest(cafe, RequestStatus.pending, day1, day1, 'Seeded cafe'),
    ]);
    final cubit = MarketplaceCubit(store);
    addTearDown(cubit.close);
    await cubit.load();

    await store.decide(cafe.id, RequestStatus.declined);

    final result = await cubit.decide(cafe.id, RequestStatus.accepted);
    expect(result.succeeded, isFalse);
    expect(result.failure, RentalFailure.conflict);
    expect(cubit.state.phase, RentalPhase.ready);
    expect(cubit.state.requests.single.status, RequestStatus.declined);
  });
}
