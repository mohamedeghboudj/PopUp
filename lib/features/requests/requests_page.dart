import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import 'requests_view.dart';

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MarketplaceCubit, RentalState>(
        builder: (context, state) {
          switch (state.phase) {
            case RentalPhase.loading:
              if (state.requests.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(),
                      SizedBox(height: 16),
                      Text('Loading requests...'),
                    ],
                  ),
                );
              }
              return Column(
                children: [
                  const LinearProgressIndicator(),
                  Expanded(child: RequestsView(requests: state.requests)),
                ],
              );
            case RentalPhase.failed:
              if (state.requests.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 40,
                          color: Theme.of(context).colorScheme.error,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Could not load saved requests.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          key: const ValueKey('requests-retry'),
                          onPressed: () =>
                              context.read<MarketplaceCubit>().load(),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  MaterialBanner(
                    content: const Text('Could not refresh saved requests.'),
                    actions: [
                      TextButton(
                        key: const ValueKey('requests-retry'),
                        onPressed: () =>
                            context.read<MarketplaceCubit>().load(),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                  Expanded(child: RequestsView(requests: state.requests)),
                ],
              );
            case RentalPhase.ready:
              return RequestsView(requests: state.requests);
          }
        },
      );
}
