import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';

class HostPage extends StatelessWidget {
  const HostPage({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MarketplaceCubit, List<RentalRequest>>(
        builder: (context, requests) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Host demo', style: Theme.of(context).textTheme.headlineSmall),
            if (requests.isEmpty)
              const Text(
                'Request a listing in Explore to try a host decision.',
              ),
            for (final r in requests)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(r.listing.name),
                      Text('Status: ${r.status.name}'),
                      if (r.status == RequestStatus.pending)
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton(
                              onPressed: () => context
                                  .read<MarketplaceCubit>()
                                  .decide(r.listing.id, RequestStatus.accepted),
                              child: const Text('Accept'),
                            ),
                            OutlinedButton(
                              onPressed: () => context
                                  .read<MarketplaceCubit>()
                                  .decide(r.listing.id, RequestStatus.declined),
                              child: const Text('Decline'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
}
