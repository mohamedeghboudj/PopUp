import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:popup/features/explore/data/catalog_repository.dart';
import 'package:popup/features/explore/data/http_catalog_repository.dart';
import 'package:popup/features/explore/explore_page.dart';
import 'package:popup/features/explore/logic/catalog_cubit.dart';
import 'package:popup/features/requests/request_action.dart';
import 'package:popup/features/requests/request_rules.dart';
import 'package:popup/shared/marketplace.dart';

import '../support/fake_rental_request_store.dart';

class _Catalog implements CatalogRepository {
  final replies = <Completer<List<Listing>>>[];
  @override
  Future<List<Listing>> fetch() {
    final reply = Completer<List<Listing>>();
    replies.add(reply);
    return reply.future;
  }
}

void main() {
  final origin = Uri.parse('http://127.0.0.1:8787');
  const cafe = {
    'id': 'cafe',
    'name': 'Café du jour',
    'commune': 'Hydra',
    'dailyDzd': 6500,
  };
  const projector = {
    'id': 'projector',
    'name': 'Projector',
    'commune': 'Kouba',
    'dailyDzd': 2000,
  };
  HttpCatalogRepository repo(Object body, {int status = 200}) =>
      HttpCatalogRepository(
        MockClient((request) async {
          expect(request.method, 'GET');
          expect(request.url, origin.resolve('/v1/listings'));
          return http.Response.bytes(utf8.encode(jsonEncode(body)), status);
        }),
        origin,
      );

  test('reads UTF-8, validates rows and returns a stable order', () async {
    final rows = await repo({
      'listings': [projector, cafe],
    }).fetch();
    expect(rows.map((row) => row.id), ['cafe', 'projector']);
    expect(rows.first.name, 'Café du jour');
    expect(rows.first.dailyDzd, 6500);
    expect(await repo({'listings': []}).fetch(), isEmpty);
  });
  test('rejects the entire response on a malformed row or envelope', () async {
    for (final body in [
      null,
      {},
      {'listings': 'x'},
      {
        'listings': [cafe, cafe],
      },
      for (final change in [
        {'id': 'other'},
        {'dailyDzd': true},
        {'dailyDzd': 0},
        {'name': ' '},
        {'commune': null},
      ])
        {
          'listings': [
            projector,
            {...cafe, ...change},
          ],
        },
    ]) {
      await expectLater(repo(body ?? []).fetch(), throwsFormatException);
    }
    await expectLater(
      repo({}, status: 503).fetch(),
      throwsA(isA<http.ClientException>()),
    );
    await expectLater(
      HttpCatalogRepository(
        MockClient((_) async => http.Response('{', 200)),
        origin,
      ).fetch(),
      throwsFormatException,
    );
  });
  testWidgets(
    'hosted catalog waits through a cold start and retries once on demand',
    (tester) async {
      var calls = 0;
      final client = MockClient((request) async {
        calls++;
        if (calls == 1) {
          await Future<void>.delayed(const Duration(seconds: 50));
          return http.Response('unavailable', 503);
        }
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'listings': [cafe],
            }),
          ),
          200,
        );
      });
      addTearDown(client.close);
      final hosted = HttpCatalogRepository(
        client,
        Uri.https('pilot.example', ''),
      );
      expect(
        HttpCatalogRepository(client, origin).timeout,
        const Duration(seconds: 13),
      );
      final cubit = CatalogCubit(hosted);
      addTearDown(cubit.close);
      final read = cubit.refresh();
      await tester.pump();
      await tester.pump(const Duration(seconds: 45));
      expect(cubit.state.phase, CatalogPhase.loading);
      await cubit.refresh();
      expect(calls, 1);
      await tester.pump(const Duration(seconds: 5));
      await read;
      expect(cubit.state.phase, CatalogPhase.unavailable);
      await cubit.refresh();
      expect(calls, 2);
      expect(cubit.state.phase, CatalogPhase.ready);
      expect(cubit.state.listings.single.dailyDzd, 6500);
    },
  );
  test('bounds a stalled HTTP request', () async {
    final slow = HttpCatalogRepository(
      MockClient((_) => Completer<http.Response>().future),
      origin,
      timeout: const Duration(milliseconds: 10),
    );
    await expectLater(slow.fetch(), throwsA(isA<TimeoutException>()));
  });
  test(
    'coalesces refreshes and ignores late completion after disposal',
    () async {
      final source = _Catalog();
      final cubit = CatalogCubit(source);
      final first = cubit.refresh();
      await cubit.refresh();
      expect(source.replies, hasLength(1));
      await cubit.close();
      source.replies.single.complete([]);
      await first;
    },
  );
  testWidgets(
    'recovers from offline examples, represents empty inventory, and passes the changed quote to Requests',
    (tester) async {
      final source = _Catalog();
      final market = MarketplaceCubit(FakeRentalRequestStore());
      addTearDown(market.close);
      await market.load();
      await tester.pumpWidget(
        BlocProvider.value(
          value: market,
          child: MaterialApp(
            home: Scaffold(body: ExplorePage(repository: source)),
          ),
        ),
      );
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      source.replies.single.completeError(Exception('offline'));
      await tester.pumpAndSettle();
      expect(find.textContaining('offline examples'), findsOneWidget);
      await tester.tap(find.text('Retry'));
      source.replies.last.complete([]);
      await tester.pumpAndSettle();
      expect(find.textContaining('No listings available'), findsOneWidget);
      await tester.tap(find.text('Refresh listings'));
      const changed = Listing('cafe', 'Café du jour', 'Hydra', 6500);
      source.replies.last.complete([changed]);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Café du jour'));
      await tester.pumpAndSettle();
      final displayed = tester
          .widget<RequestAction>(find.byType(RequestAction))
          .listing;
      expect(displayed, same(changed));
      final start = DateTime(2027, 1, 1), end = DateTime(2027, 1, 2);
      await market.request(demoListings.first, start: start, end: end);
      expect(quoteFor(displayed, start, end).totalDzd, 14300);
      expect(
        quoteFor(market.state.requests.single.listing, start, end).totalDzd,
        13200,
      );
    },
  );
}
