import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:popup/core/connected/rental_api.dart';

void main() {
  final origin = Uri.parse('https://example.test');
  test(
    'uses a fresh ID token, one stable submission ID and no client UID',
    () async {
      var count = 0;
      final draft = BookingDraft.create(
        listingId: 'cafe',
        startDay: '2027-01-02',
        endDay: '2027-01-03',
        activity: 'Workshop',
        dailyDzd: 6000,
      );
      final api = HttpRentalApi(
        origin,
        MockClient((req) async {
          expect(req.headers['authorization'], 'Bearer test-${++count}');
          expect(req.url.path, '/v1/requests');
          expect(req.method, 'POST');
          final fields = jsonDecode(req.body) as Map<String, dynamic>;
          expect(fields['id'], draft.id);
          expect(
            fields.keys,
            unorderedEquals([
              'id',
              'listingId',
              'activity',
              'startDay',
              'endDay',
              'dailyDzd',
            ]),
          );
          return http.Response(
            jsonEncode({
              'request': {
                ...fields,
                'status': 'pending',
                'name': 'Cafe',
                'commune': 'Hydra',
                'feeDzd': 1200,
                'totalDzd': 13200,
                'expiresAt': '2027-01-02T07:00:00+00:00',
              },
            }),
            200,
          );
        }),
        () async => 'test-${count + 1}',
      );
      expect((await api.submit(draft)).totalDzd, 13200);
      expect((await api.submit(draft)).id, draft.id);
    },
  );
  test(
    'authorization fails before sending a request without a token',
    () async {
      final api = HttpRentalApi(
        origin,
        MockClient((_) async => fail('unexpected request')),
        () async => null,
      );
      await expectLater(
        api.me(),
        throwsA(
          isA<ApiFailure>().having((e) => e.code, 'code', 'unauthorized'),
        ),
      );
    },
  );
  test('rejects insecure origins and maps conflicts without retry', () async {
    var count = 0;
    final client = MockClient((req) async {
      count++;
      expect(
        req.url.path,
        '/v1/requests/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa/decision',
      );
      expect(req.body, '{"status":"accepted"}');
      return http.Response('{"error":"dates_unavailable"}', 409);
    });
    expect(
      () => HttpRentalApi(
        Uri.parse('http://example.test'),
        client,
        () async => 'x',
      ),
      throwsArgumentError,
    );
    final api = HttpRentalApi(origin, client, () async => 'x');
    await expectLater(
      api.decide('a' * 32, HostDecision.accepted),
      throwsA(
        isA<ApiFailure>().having((e) => e.code, 'code', 'dates_unavailable'),
      ),
    );
    expect(count, 1);
  });
}
