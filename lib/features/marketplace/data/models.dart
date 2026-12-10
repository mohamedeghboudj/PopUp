enum RequestStatus { pending, accepted, declined }

class Listing {
  const Listing(this.id, this.name, this.commune, this.dailyDzd);
  final String id;
  final String name;
  final String commune;
  final int dailyDzd;
}

const demoListings = [
  Listing('cafe', 'The café corner', 'Hydra', 6000),
  Listing('projector', 'Portable projector', 'Kouba', 2000),
];

class RentalRequest {
  const RentalRequest(
    this.listing,
    this.status,
    this.start,
    this.end,
    this.activity,
  );
  final Listing listing;
  final RequestStatus status;
  final DateTime start;
  final DateTime end;
  final String activity;
}
