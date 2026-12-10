import '../data/models.dart';

enum RentalPhase { loading, ready, failed }

enum RentalFailure { duplicate, invalid, conflict, storage }

class RentalState {
  RentalState(this.phase, Iterable<RentalRequest> requests)
    : requests = List.unmodifiable(requests);

  final RentalPhase phase;
  final List<RentalRequest> requests;
}

class RentalResult {
  const RentalResult.success() : failure = null;
  const RentalResult.failed(RentalFailure this.failure);

  final RentalFailure? failure;
  bool get succeeded => failure == null;
}
