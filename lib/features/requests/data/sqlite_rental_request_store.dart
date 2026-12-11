import 'package:sqflite/sqflite.dart';

import '../../../core/database/rental_database.dart';
import '../../../shared/marketplace.dart';
import '../request_rules.dart';
import 'rental_request_store.dart';

/// Typed persistence failure raised by [RentalRequestStore] implementations.
class RentalStoreException implements Exception {
  const RentalStoreException(this.failure, [this.message]);

  final RentalFailure failure;
  final String? message;

  @override
  String toString() =>
      'RentalStoreException(${failure.name}${message == null ? '' : ': $message'})';
}

/// SQLite-backed implementation of [RentalRequestStore].
class SqliteRentalRequestStore implements RentalRequestStore {
  SqliteRentalRequestStore(this._database);

  final RentalDatabase _database;

  @override
  Future<List<RentalRequest>> load() async {
    try {
      final db = await _database.open();
      final rows = await db.query(
        RentalDatabase.tableName,
        orderBy: 'rowid ASC',
      );
      return List.unmodifiable([for (final row in rows) _fromRow(row)]);
    } on RentalStoreException {
      rethrow;
    } catch (e) {
      throw RentalStoreException(RentalFailure.storage, e.toString());
    }
  }

  @override
  Future<void> insert(RentalRequest request) async {
    final name = request.listing.name.trim();
    final commune = request.listing.commune.trim();
    final activity = request.activity.trim();
    final start = toLocalDate(request.start);
    final end = toLocalDate(request.end);

    if (request.listing.id.trim().isEmpty ||
        name.isEmpty ||
        commune.isEmpty ||
        request.listing.dailyDzd <= 0 ||
        activity.isEmpty ||
        end.isBefore(start) ||
        request.status != RequestStatus.pending) {
      throw const RentalStoreException(
        RentalFailure.invalid,
        'Invalid rental request snapshot.',
      );
    }

    try {
      final db = await _database.open();
      await db.insert(RentalDatabase.tableName, {
        'listing_id': request.listing.id,
        'listing_name': name,
        'commune': commune,
        'daily_dzd': request.listing.dailyDzd,
        'start_day': formatIsoDate(start),
        'end_day': formatIsoDate(end),
        'activity': activity,
        'status': request.status.name,
      }, conflictAlgorithm: ConflictAlgorithm.abort);
    } on DatabaseException catch (e) {
      if (e.isUniqueConstraintError()) {
        throw const RentalStoreException(
          RentalFailure.duplicate,
          'A request for this listing already exists.',
        );
      }
      throw RentalStoreException(RentalFailure.storage, e.toString());
    } catch (e) {
      if (e is RentalStoreException) rethrow;
      throw RentalStoreException(RentalFailure.storage, e.toString());
    }
  }

  @override
  Future<void> decide(String listingId, RequestStatus decision) async {
    if (listingId.trim().isEmpty || decision == RequestStatus.pending) {
      throw const RentalStoreException(
        RentalFailure.invalid,
        'Decision must be accepted or declined for a valid listing.',
      );
    }

    try {
      final db = await _database.open();
      final changed = await db.rawUpdate(
        'UPDATE ${RentalDatabase.tableName} '
        "SET status = ? WHERE listing_id = ? AND status = 'pending'",
        [decision.name, listingId],
      );
      if (changed == 0) {
        throw const RentalStoreException(
          RentalFailure.conflict,
          'No pending request found for this listing.',
        );
      }
      if (changed != 1) {
        throw RentalStoreException(
          RentalFailure.storage,
          'Unexpected update count: $changed',
        );
      }
    } on RentalStoreException {
      rethrow;
    } catch (e) {
      throw RentalStoreException(RentalFailure.storage, e.toString());
    }
  }

  RentalRequest _fromRow(Map<String, Object?> row) {
    final listingId = row['listing_id'] as String?;
    final listingName = row['listing_name'] as String?;
    final commune = row['commune'] as String?;
    final dailyDzd = row['daily_dzd'] as int?;
    final startDay = row['start_day'] as String?;
    final endDay = row['end_day'] as String?;
    final activity = row['activity'] as String?;
    final statusName = row['status'] as String?;

    if (listingId == null ||
        listingName == null ||
        commune == null ||
        dailyDzd == null ||
        dailyDzd <= 0 ||
        startDay == null ||
        endDay == null ||
        activity == null ||
        statusName == null) {
      throw const RentalStoreException(
        RentalFailure.storage,
        'Corrupt rental_requests row.',
      );
    }

    final status = RequestStatus.values.where((s) => s.name == statusName);
    if (status.isEmpty) {
      throw RentalStoreException(
        RentalFailure.storage,
        'Unknown status: $statusName',
      );
    }

    final start = parseIsoDate(startDay);
    final end = parseIsoDate(endDay);
    if (start == null || end == null || end.isBefore(start)) {
      throw const RentalStoreException(
        RentalFailure.storage,
        'Invalid stored date range.',
      );
    }

    return RentalRequest(
      Listing(listingId, listingName, commune, dailyDzd),
      status.first,
      start,
      end,
      activity,
    );
  }
}
