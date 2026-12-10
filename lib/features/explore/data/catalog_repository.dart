import '../../../shared/marketplace.dart';

/// Supplies public listing snapshots. Implementations throw on transport or format errors.
abstract interface class CatalogRepository {
  Future<List<Listing>> fetch();
}
