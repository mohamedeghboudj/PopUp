import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../shared/marketplace.dart';
import '../data/catalog_repository.dart';

enum CatalogPhase { local, loading, ready, unavailable }

class CatalogState {
  const CatalogState(this.phase, this.listings);
  final CatalogPhase phase;
  final List<Listing> listings;
}

class CatalogCubit extends Cubit<CatalogState> {
  CatalogCubit(this.repository)
    : super(const CatalogState(CatalogPhase.local, demoListings));
  final CatalogRepository? repository;

  Future<void> refresh() async {
    final source = repository;
    if (source == null || isClosed || state.phase == CatalogPhase.loading) {
      return;
    }
    emit(const CatalogState(CatalogPhase.loading, []));
    try {
      final rows = await source.fetch();
      if (!isClosed) {
        emit(CatalogState(CatalogPhase.ready, List.unmodifiable(rows)));
      }
    } on Exception {
      if (!isClosed) {
        emit(const CatalogState(CatalogPhase.unavailable, demoListings));
      }
    }
  }
}
