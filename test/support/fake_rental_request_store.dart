import 'dart:async';

import 'package:popup/features/requests/data/rental_request_store.dart';
import 'package:popup/features/requests/data/sqlite_rental_request_store.dart';
import 'package:popup/shared/marketplace.dart';

/// In-memory [RentalRequestStore] for fast unit and widget tests.
class FakeRentalRequestStore implements RentalRequestStore {
  FakeRentalRequestStore([Iterable<RentalRequest> initial = const []])
    : _rows = [...initial];

  final List<RentalRequest> _rows;

  bool failOnLoad = false;
  bool failOnInsert = false;
  bool failOnDecide = false;
  Completer<void>? gate;

  List<RentalRequest> get snapshot => List.unmodifiable(_rows);

  @override
  Future<List<RentalRequest>> load() async {
    if (gate != null) await gate!.future;
    if (failOnLoad) {
      throw const RentalStoreException(RentalFailure.storage, 'load failed');
    }
    return List.unmodifiable(_rows);
  }

  @override
  Future<void> insert(RentalRequest request) async {
    if (gate != null) await gate!.future;
    if (failOnInsert) {
      throw const RentalStoreException(RentalFailure.storage, 'insert failed');
    }
    if (_rows.any((r) => r.listing.id == request.listing.id)) {
      throw const RentalStoreException(RentalFailure.duplicate);
    }
    _rows.add(request);
  }

  @override
  Future<void> decide(String listingId, RequestStatus decision) async {
    if (gate != null) await gate!.future;
    if (failOnDecide) {
      throw const RentalStoreException(RentalFailure.storage, 'decide failed');
    }
    if (decision == RequestStatus.pending) {
      throw const RentalStoreException(RentalFailure.invalid);
    }
    final index = _rows.indexWhere(
      (r) => r.listing.id == listingId && r.status == RequestStatus.pending,
    );
    if (index == -1) {
      throw const RentalStoreException(RentalFailure.conflict);
    }
    final current = _rows[index];
    _rows[index] = RentalRequest(
      current.listing,
      decision,
      current.start,
      current.end,
      current.activity,
    );
  }
}
