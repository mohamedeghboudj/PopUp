import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import 'host_request_card.dart';

class HostPage extends StatelessWidget {
  const HostPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: BlocBuilder<MarketplaceCubit, RentalState>(
        builder: (context, state) {
          if (state.phase == RentalPhase.loading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.phase == RentalPhase.failed) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      state.requests.isEmpty
                          ? 'Could not load saved requests.'
                          : 'Could not refresh saved requests.',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => context.read<MarketplaceCubit>().load(),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }
          final requests = state.requests;
          final pending = requests.where(
            (r) => r.status == RequestStatus.pending,
          );
          final decided = requests.where(
            (r) => r.status != RequestStatus.pending,
          );
          return ListView(
            padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 32),
            children: [
              Semantics(
                header: true,
                child: Text(
                  'Host inbox',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              if (requests.isEmpty)
                Card.outlined(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'No requests yet. Choose a listing in Explore and send a rental request to see it here.',
                      style: theme.textTheme.bodyLarge,
                    ),
                  ),
                ),
              for (final (label, group) in [
                ('Awaiting your decision', pending),
                ('Past decisions', decided),
              ])
                if (group.isNotEmpty) ...[
                  Semantics(
                    header: true,
                    child: Text(label, style: theme.textTheme.titleMedium),
                  ),
                  const SizedBox(height: 8),
                  for (final r in group)
                    HostRequestCard(
                      key: ValueKey('host-card-${r.listing.id}'),
                      request: r,
                    ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }
}
