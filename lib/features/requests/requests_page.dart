import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/marketplace.dart';
import 'requests_view.dart';

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MarketplaceCubit, RentalState>(
        builder: (context, state) {
          final l10n = AppLocalizations.of(context)!;
          switch (state.phase) {
            case RentalPhase.loading:
              if (state.requests.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(l10n.requestsLoading),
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
                          l10n.requestsLoadFailed,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 16),
                        FilledButton(
                          key: const ValueKey('requests-retry'),
                          onPressed: () =>
                              context.read<MarketplaceCubit>().load(),
                          child: Text(l10n.requestsRetry),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  MaterialBanner(
                    content: Text(l10n.requestsRefreshFailed),
                    actions: [
                      TextButton(
                        key: const ValueKey('requests-retry'),
                        onPressed: () =>
                            context.read<MarketplaceCubit>().load(),
                        child: Text(l10n.requestsRetry),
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
