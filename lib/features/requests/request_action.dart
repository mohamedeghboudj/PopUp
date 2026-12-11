import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import 'request_form_page.dart';

/// Explore embeds this entry point. Requests owns its form and submission UX.
class RequestAction extends StatelessWidget {
  const RequestAction({required this.listing, super.key});

  final Listing listing;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MarketplaceCubit, RentalState>(
        builder: (context, state) {
          final sent = state.requests.any((r) => r.listing.id == listing.id);
          final loading =
              state.phase == RentalPhase.loading && state.requests.isEmpty;
          final failedInitialLoad =
              state.phase == RentalPhase.failed && state.requests.isEmpty;

          if (failedInitialLoad) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Could not load saved requests.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: Theme.of(context).colorScheme.error),
                ),
                const SizedBox(height: 8),
                FilledButton(
                  key: const ValueKey('request-retry'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(52),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () => context.read<MarketplaceCubit>().load(),
                  child: const Text('Retry'),
                ),
              ],
            );
          }

          return FilledButton(
            key: sent ? null : const ValueKey('request-open'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            onPressed: (sent || loading)
                ? null
                : () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => RequestFormPage(listing: listing),
                    ),
                  ),
            child: Text(sent ? 'Request recorded' : 'Request dates'),
          );
        },
      );
}
