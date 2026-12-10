import '../../../shared/marketplace.dart';

/// One request per listing per installation for the course demo.
abstract interface class RentalRequestStore {
  Future<List<RentalRequest>> load();

  /// Throws on duplicates, invalid values, or failed writes.
  Future<void> insert(RentalRequest request);

  /// Updates exactly one pending request or throws a conflict.
  Future<void> decide(String listingId, RequestStatus decision);
}
