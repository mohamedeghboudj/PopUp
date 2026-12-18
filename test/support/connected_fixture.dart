import 'package:popup/core/connected/rental_api.dart';

/// For widget tests only. Inject this object into either feature independently.
class FixtureApi implements RentalApi {
  FixtureApi(this.account, {List<Booking> rows = const []})
    : rows = List.of(rows);
  Account account;
  final List<Booking> rows;
  ApiFailure? failure;

  void _check() {
    if (failure != null) throw failure!;
  }

  @override
  Future<Account> me() async {
    _check();
    return account;
  }

  @override
  Future<Account> addRole(Workspace role) async {
    _check();
    return account = Account(account.uid, {
      ...account.roles,
      role,
    }, account.ownedListingIds);
  }

  @override
  Future<List<Booking>> inbox(Workspace workspace) async {
    _check();
    if (!account.roles.contains(workspace)) throw const ApiFailure('forbidden');
    return List.unmodifiable(rows);
  }

  @override
  Future<Booking> submit(BookingDraft draft) async {
    _check();
    for (final row in rows) {
      if (row.draft.id == draft.id) return row;
    }
    final days =
        DateTime.parse('${draft.endDay}T00:00:00Z')
            .difference(DateTime.parse('${draft.startDay}T00:00:00Z'))
            .inDays +
        1;
    final total = days * draft.dailyDzd;
    final fee = (total + 5) ~/ 10;
    final cafe = draft.listingId == 'cafe';
    final row = Booking(
      draft: draft,
      name: cafe ? 'The café corner' : 'Portable projector',
      commune: cafe ? 'Hydra' : 'Kouba',
      status: BookingStatus.pending,
      expiresAt: DateTime.utc(2027, 1, 2, 7),
      feeDzd: fee,
      totalDzd: total + fee,
    );
    rows.add(row);
    return row;
  }

  Booking _set(String id, String target) {
    _check();
    final index = rows.indexWhere((r) => r.draft.id == id);
    if (index < 0) throw const ApiFailure('forbidden');
    return rows[index] = Booking.fromJson({
      ...(rows[index].toJson()..remove('arrival')),
      'status': target,
    });
  }

  @override
  Future<Booking> decide(String id, HostDecision decision) async =>
      _set(id, decision.name);
  @override
  Future<Booking> cancel(String id) async => _set(id, 'cancelled');
}
