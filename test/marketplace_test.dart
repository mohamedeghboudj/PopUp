import 'package:flutter_test/flutter_test.dart';
import 'package:popup/shared/marketplace.dart';

void main() {
  test(
    'a duplicate tap creates one request and a final decision is preserved',
    () async {
      final store = MarketplaceCubit();
      addTearDown(store.close);
      final cafe = demoListings.first;
      store.request(cafe);
      store.request(cafe);
      expect(store.state.single.status, RequestStatus.pending);
      store.decide(cafe.id, RequestStatus.accepted);
      store.decide(cafe.id, RequestStatus.declined);
      expect(store.state.single.status, RequestStatus.accepted);
    },
  );
}
