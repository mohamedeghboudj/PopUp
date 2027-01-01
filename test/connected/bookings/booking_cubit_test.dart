import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:popup/core/connected/rental_api.dart';
import 'package:popup/features/marketplace/connected/booking_cache.dart';
import 'package:popup/features/marketplace/connected/booking_cubit.dart';

import '../../support/connected_fixture.dart';

class MemoryCache implements BookingCache {
  List<Booking> rows = [];
  final drafts = <String, BookingDraft>{};
  bool fail = false;
  @override
  Future<void> close() async {}
  @override
  Future<List<Booking>> read(String uid, Workspace workspace) async => rows;
  @override
  Future<void> replace(
    String uid,
    Workspace workspace,
    List<Booking> next,
  ) async {
    if (fail) throw StateError('disk');
    rows = next;
  }

  @override
  Future<void> remember(String uid, BookingDraft draft) async {
    drafts[draft.id] = draft;
  }

  @override
  Future<List<BookingDraft>> pending(String uid) async =>
      drafts.values.toList();
  @override
  Future<void> forget(String uid, String id) async {
    drafts.remove(id);
  }
}

class DelayedApi extends FixtureApi {
  DelayedApi(super.account);
  final gate = Completer<void>();
  int calls = 0;
  @override
  Future<Booking> submit(BookingDraft draft) async {
    calls++;
    await gate.future;
    return super.submit(draft);
  }
}

void main() {
  final account = Account('one', [Workspace.renter], []);
  late MemoryCache cache;
  late DelayedApi api;
  BookingCubit create() => BookingCubit(
    account: account,
    workspace: Workspace.renter,
    api: api,
    cache: cache,
  );
  final draft = BookingDraft.create(
    listingId: 'cafe',
    startDay: '2027-08-01',
    endDay: '2027-08-02',
    activity: 'معرض Paper',
    dailyDzd: 6000,
  );
  setUp(() {
    cache = MemoryCache();
    api = DelayedApi(account);
  });
  test(
    'pending ID survives timeout and restart, repeated tap sends once',
    () async {
      final c = create();
      api.failure = const ApiFailure('timeout');
      final first = c.submit(draft);
      await c.submit(draft);
      api.gate.complete();
      await first;
      expect(api.calls, 1);
      expect(cache.drafts.keys, [draft.id]);
      await c.close();
      final next = create();
      api.failure = null;
      await next.refresh();
      await next.submit(next.state.pending.single);
      expect(next.state.rows.single.totalDzd, 13200);
      expect(cache.drafts, isEmpty);
      await next.close();
    },
  );
  test('cached history stays read-only and cannot reveal arrival', () async {
    final c = create();
    final row = await FixtureApi(account).submit(draft);
    cache.rows = [
      Booking.fromJson({
        ...row.toJson(),
        'status': 'accepted',
        'arrival': 'private',
      }),
    ];
    api.failure = const ApiFailure('timeout');
    await c.refresh();
    expect(c.state.stale, isTrue);
    expect(c.state.rows.single.arrival, isNull);
    await c.cancel(row.id);
    expect(api.rows, isEmpty);
    await c.close();
  });
  test('server result survives disk failure without a second submit', () async {
    final c = create();
    cache.fail = true;
    api.gate.complete();
    await c.submit(draft);
    expect(c.state.rows.single.id, draft.id);
    expect(c.state.errorCode, 'cache');
    expect(api.calls, 1);
    await c.close();
  });
  test('a late result never updates the disposed workspace', () async {
    final c = create();
    final task = c.submit(draft);
    await Future<void>.delayed(Duration.zero);
    await c.close();
    api.gate.complete();
    await task;
    expect(cache.rows, isEmpty);
  });
}
