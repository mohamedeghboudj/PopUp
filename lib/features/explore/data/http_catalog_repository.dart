import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/marketplace.dart';
import 'catalog_repository.dart';

class HttpCatalogRepository implements CatalogRepository {
  // The free host can take a minute to wake up. Keep USB failures quick.
  HttpCatalogRepository(this.client, this.origin, {Duration? timeout})
    : timeout =
          timeout ?? Duration(seconds: origin.scheme == 'https' ? 75 : 13);
  final http.Client client;
  final Uri origin;
  final Duration timeout;

  @override
  Future<List<Listing>> fetch() async {
    final response = await client
        .get(origin.resolve('/v1/listings'))
        .timeout(timeout);
    if (response.statusCode != 200) {
      throw http.ClientException('Catalogue unavailable', origin);
    }
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    if (body is! Map || body['listings'] is! List) {
      throw const FormatException('Expected listings');
    }
    final listings = <String, Listing>{};
    const ids = ['cafe', 'projector'];
    for (final row in body['listings'] as List) {
      if (row
          case {
            'id': String id,
            'name': String name,
            'commune': String commune,
            'dailyDzd': int rate,
          }
          when ids.contains(id) &&
              !listings.containsKey(id) &&
              name.trim().isNotEmpty &&
              commune.trim().isNotEmpty &&
              rate > 0) {
        listings[id] = Listing(id, name.trim(), commune.trim(), rate);
      } else {
        throw const FormatException('Invalid listing');
      }
    }
    return List.unmodifiable([for (final id in ids) ?listings[id]]);
  }
}
