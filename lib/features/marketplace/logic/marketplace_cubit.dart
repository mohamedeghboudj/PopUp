import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/models.dart';

class MarketplaceCubit extends Cubit<List<RentalRequest>> {
  MarketplaceCubit() : super(const []);

  void request(
    Listing listing, {
    DateTime? start,
    DateTime? end,
    String activity = 'Demo rental',
  }) {
    if (state.any((r) => r.listing.id == listing.id)) return;
    final first = start ?? DateTime.now();
    final last = end ?? first;
    if (last.isBefore(first) || activity.trim().isEmpty) return;
    emit(
      List.unmodifiable([
        ...state,
        RentalRequest(
          listing,
          RequestStatus.pending,
          first,
          last,
          activity.trim(),
        ),
      ]),
    );
  }

  void decide(String listingId, RequestStatus decision) {
    if (decision == RequestStatus.pending) return;
    if (!state.any(
      (r) => r.listing.id == listingId && r.status == RequestStatus.pending,
    )) {
      return;
    }
    emit(
      List.unmodifiable([
        for (final r in state)
          if (r.listing.id == listingId && r.status == RequestStatus.pending)
            RentalRequest(r.listing, decision, r.start, r.end, r.activity)
          else
            r,
      ]),
    );
  }
}
