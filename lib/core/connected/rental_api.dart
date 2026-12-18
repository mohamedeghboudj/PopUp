import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:http/http.dart' as http;

enum Workspace { renter, host }

enum HostDecision { accepted, declined }

enum BookingStatus { pending, accepted, declined, cancelled, expired }

typedef Json = Map<String, dynamic>;
typedef IdTokenReader = Future<String?> Function();

class ApiFailure implements Exception {
  const ApiFailure(this.code);
  final String code;
}

class Account {
  Account(this.uid, Iterable<Workspace> roles, Iterable<String> ownedListingIds)
    : roles = Set.unmodifiable(roles),
      ownedListingIds = Set.unmodifiable(ownedListingIds);
  final String uid;
  final Set<Workspace> roles;
  final Set<String> ownedListingIds;

  factory Account.fromJson(Json data) => Account(
    data['uid'] as String,
    (data['roles'] as List).cast<String>().map(Workspace.values.byName),
    (data['ownedListingIds'] as List).cast<String>(),
  );
}

class BookingDraft {
  const BookingDraft({
    required this.id,
    required this.listingId,
    required this.startDay,
    required this.endDay,
    required this.activity,
    required this.dailyDzd,
  });
  final String id, listingId, startDay, endDay, activity;
  final int dailyDzd;

  factory BookingDraft.create({
    required String listingId,
    required String startDay,
    required String endDay,
    required String activity,
    required int dailyDzd,
  }) {
    final random = Random.secure();
    final id = List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return BookingDraft(
      id: id,
      listingId: listingId,
      startDay: startDay,
      endDay: endDay,
      activity: activity.trim(),
      dailyDzd: dailyDzd,
    );
  }

  factory BookingDraft.fromJson(Json j) => BookingDraft(
    id: j['id'],
    listingId: j['listingId'],
    startDay: j['startDay'],
    endDay: j['endDay'],
    activity: j['activity'],
    dailyDzd: j['dailyDzd'],
  );
  Json toJson() => {
    'id': id,
    'listingId': listingId,
    'startDay': startDay,
    'endDay': endDay,
    'activity': activity,
    'dailyDzd': dailyDzd,
  };
}

class Booking {
  const Booking({
    required this.draft,
    required this.name,
    required this.commune,
    required this.status,
    required this.expiresAt,
    required this.feeDzd,
    required this.totalDzd,
    this.arrival,
  });
  final BookingDraft draft;
  String get id => draft.id;
  final String name, commune;
  final BookingStatus status;
  final DateTime expiresAt;
  final int feeDzd, totalDzd;
  final String? arrival;

  factory Booking.fromJson(Json j) => Booking(
    draft: BookingDraft.fromJson(j),
    name: j['name'],
    commune: j['commune'],
    status: BookingStatus.values.byName(j['status']),
    expiresAt: DateTime.parse(j['expiresAt']).toUtc(),
    feeDzd: j['feeDzd'],
    totalDzd: j['totalDzd'],
    arrival: j['arrival'],
  );
  Json toJson() => {
    ...draft.toJson(),
    'name': name,
    'commune': commune,
    'status': status.name,
    'expiresAt': expiresAt.toUtc().toIso8601String(),
    'feeDzd': feeDzd,
    'totalDzd': totalDzd,
    if (arrival != null) 'arrival': arrival,
  };
}

abstract interface class RentalApi {
  Future<Account> me();
  Future<Account> addRole(Workspace role);
  Future<List<Booking>> inbox(Workspace workspace);
  Future<Booking> submit(BookingDraft draft);
  Future<Booking> decide(String id, HostDecision decision);
  Future<Booking> cancel(String id);
}

class HttpRentalApi implements RentalApi {
  HttpRentalApi(this.origin, this.client, this.readToken) {
    if (!origin.hasAuthority ||
        origin.host.isEmpty ||
        origin.userInfo.isNotEmpty ||
        origin.hasQuery ||
        origin.hasFragment ||
        (origin.path.isNotEmpty && origin.path != '/') ||
        origin.scheme != 'https') {
      throw ArgumentError('Use an HTTPS origin');
    }
  }
  final Uri origin;
  final http.Client client;
  final IdTokenReader readToken;

  Future<T> _send<T>(
    String method,
    String path,
    T Function(Json) parse, [
    Json? body,
  ]) async {
    try {
      final token = await readToken().timeout(const Duration(seconds: 15));
      if (token == null || token.isEmpty) {
        throw const ApiFailure('unauthorized');
      }
      final req = http.Request(method, origin.resolve(path))
        ..followRedirects = false;
      req.headers['Authorization'] = 'Bearer $token';
      if (body != null) {
        req.headers['Content-Type'] = 'application/json; charset=utf-8';
        req.body = jsonEncode(body);
      }
      final response = await client
          .send(req)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 60));
      if (response.statusCode >= 500) throw const ApiFailure('unavailable');
      final data = jsonDecode(utf8.decode(response.bodyBytes)) as Json;
      if (response.statusCode != 200) throw ApiFailure(data['error'] as String);
      return parse(data);
    } on ApiFailure {
      rethrow;
    } on TimeoutException {
      throw const ApiFailure('timeout');
    } on FormatException {
      throw const ApiFailure('bad_response');
    } on TypeError {
      throw const ApiFailure('bad_response');
    } on ArgumentError {
      throw const ApiFailure('bad_response');
    } on Exception {
      throw const ApiFailure('unavailable');
    }
  }

  String _path(String id) {
    if (!RegExp(r'^[0-9a-f]{32}$').hasMatch(id)) {
      throw const ApiFailure('invalid');
    }
    return '/v1/requests/$id';
  }

  @override
  Future<Account> me() => _send('GET', '/v1/me', Account.fromJson);
  @override
  Future<Account> addRole(Workspace role) =>
      _send('PUT', '/v1/me/roles/${role.name}', Account.fromJson);
  @override
  Future<List<Booking>> inbox(Workspace workspace) => _send(
    'GET',
    '/v1/requests?workspace=${workspace.name}',
    (j) => List.unmodifiable(
      (j['requests'] as List).cast<Json>().map(Booking.fromJson),
    ),
  );
  @override
  Future<Booking> submit(BookingDraft draft) => _send(
    'POST',
    '/v1/requests',
    (j) => Booking.fromJson(j['request']),
    draft.toJson(),
  );
  @override
  Future<Booking> decide(String id, HostDecision decision) => _send(
    'PUT',
    '${_path(id)}/decision',
    (j) => Booking.fromJson(j['request']),
    {'status': decision.name},
  );
  @override
  Future<Booking> cancel(String id) => _send(
    'PUT',
    '${_path(id)}/cancel',
    (j) => Booking.fromJson(j['request']),
    {},
  );
}
