import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import 'host_request_card.dart';

class HostPage extends StatelessWidget {
  const HostPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: BlocBuilder<MarketplaceCubit, List<RentalRequest>>(
        builder: (context, requests) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Your hosting', style: theme.textTheme.titleMedium),
              const SizedBox(height: 24),
              Text(
                'A little space.\nA new possibility.',
                style: theme.textTheme.headlineMedium,
              ),
              const SizedBox(height: 24),
              Text('Requests to review', style: theme.textTheme.titleMedium),
              const SizedBox(height: 12),
              if (requests.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'No requests yet. Open Explore, pick a listing and '
                      'send a request to try the host flow.',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                )
              else
                for (final r in requests)
                  HostRequestCard(
                    key: ValueKey('host-card-${r.listing.id}'),
                    request: r,
                  ),
            ],
          );
        },
      ),
    );
  }
}
