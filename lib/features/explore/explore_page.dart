import 'package:flutter/material.dart';

import '../requests/request_action.dart';
import '../../shared/marketplace.dart';

class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('Rent by the day', style: Theme.of(context).textTheme.headlineSmall),
      const SizedBox(height: 16),
      for (final listing in demoListings)
        Card(
          child: ListTile(
            title: Text(listing.name),
            subtitle: Text(
              '${listing.commune} · ${listing.dailyDzd} DZD / day',
            ),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Listing details')),
                  body: ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      Text(
                        listing.name,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Text('${listing.commune}, Algiers'),
                      const SizedBox(height: 16),
                      Text('One-day demo request · ${listing.dailyDzd} DZD'),
                      const SizedBox(height: 24),
                      RequestAction(listing: listing),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
