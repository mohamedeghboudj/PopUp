import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../requests/data/rental_request_store.dart';
import '../../requests/request_rules.dart';
import '../data/models.dart';
import 'rental_state.dart';

/// Shared rental state coordinator backed by [RentalRequestStore].
class MarketplaceCubit extends Cubit<RentalState> {
  MarketplaceCubit(this._store)
    : super(RentalState(RentalPhase.loading, const []));

  final RentalRequestStore _store;
  Future<void> _pending = Future<void>.value();
  bool _restored = false;

  Future<T> _serialize<T>(Future<T> Function() operation) {
    final completer = Completer<T>();
    _pending = _pending.then((_) async {
      try {
        completer.complete(await operation());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  /// Restores persisted requests from [_store] into state.
  Future<RentalResult> load() => _serialize(() async {
    if (!isClosed) {
      emit(RentalState(RentalPhase.loading, state.requests));
    }
    try {
      final loaded = await _store.load();
      _restored = true;
      if (!isClosed) {
        emit(RentalState(RentalPhase.ready, loaded));
      }
      return const RentalResult.success();
    } on RentalStoreException catch (e) {
      if (!isClosed) {
        emit(RentalState(RentalPhase.failed, state.requests));
      }
      return RentalResult.failed(e.failure);
    } catch (_) {
      if (!isClosed) {
        emit(RentalState(RentalPhase.failed, state.requests));
      }
      return const RentalResult.failed(RentalFailure.storage);
    }
  });

  /// Submits and persists a new pending rental request for [listing].
  Future<RentalResult> request(
    Listing listing, {
    DateTime? start,
    DateTime? end,
    String activity = 'Demo rental',
  }) => _serialize(() async {
    if (!_restored) {
      return const RentalResult.failed(RentalFailure.storage);
    }

    final first = toLocalDate(start ?? DateTime.now());
    final last = toLocalDate(end ?? first);
    final trimmed = activity.trim();

    if (listing.id.trim().isEmpty ||
        listing.name.trim().isEmpty ||
        listing.commune.trim().isEmpty ||
        listing.dailyDzd <= 0 ||
        last.isBefore(first) ||
        trimmed.isEmpty) {
      return const RentalResult.failed(RentalFailure.invalid);
    }

    if (state.requests.any((r) => r.listing.id == listing.id)) {
      return const RentalResult.failed(RentalFailure.duplicate);
    }

    final rental = RentalRequest(
      listing,
      RequestStatus.pending,
      first,
      last,
      trimmed,
    );

    try {
      await _store.insert(rental);
      if (!isClosed) {
        emit(RentalState(RentalPhase.ready, [...state.requests, rental]));
      }
      return const RentalResult.success();
    } on RentalStoreException catch (e) {
      return RentalResult.failed(e.failure);
    } catch (_) {
      return const RentalResult.failed(RentalFailure.storage);
    }
  });

  /// Records a terminal host decision for a pending request.
  Future<RentalResult> decide(String listingId, RequestStatus decision) =>
      _serialize(() async {
        if (!_restored) {
          return const RentalResult.failed(RentalFailure.storage);
        }
        if (listingId.trim().isEmpty || decision == RequestStatus.pending) {
          return const RentalResult.failed(RentalFailure.invalid);
        }

        try {
          await _store.decide(listingId, decision);
          if (!isClosed) {
            emit(
              RentalState(RentalPhase.ready, [
                for (final r in state.requests)
                  if (r.listing.id == listingId &&
                      r.status == RequestStatus.pending)
                    RentalRequest(
                      r.listing,
                      decision,
                      r.start,
                      r.end,
                      r.activity,
                    )
                  else
                    r,
              ]),
            );
          }
          return const RentalResult.success();
        } on RentalStoreException catch (e) {
          if (e.failure == RentalFailure.conflict) {
            try {
              final fresh = await _store.load();
              if (!isClosed) {
                emit(RentalState(RentalPhase.ready, fresh));
              }
            } catch (_) {
              // Keep last committed state if refresh fails.
            }
          }
          return RentalResult.failed(e.failure);
        } catch (_) {
          return const RentalResult.failed(RentalFailure.storage);
        }
      });
}
