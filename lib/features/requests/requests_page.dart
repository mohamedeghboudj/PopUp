import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import 'request_rules.dart';

/// Renter-facing list of submitted rental requests and their live host status.
class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocBuilder<MarketplaceCubit, List<RentalRequest>>(
      builder: (context, requests) {
        if (requests.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.event_note_outlined,
                    size: 48,
                    color: colors.primary,
                  ),
                  const SizedBox(height: 16),
                  Text('No requests yet', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    'Browse Explore, choose a listing, and request dates to see its status here.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return SingleChildScrollView(
          padding: const EdgeInsetsDirectional.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Your requests', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 12),
              for (final request in requests)
                _RequestStatusCard(request: request),
            ],
          ),
        );
      },
    );
  }
}

class _RequestStatusCard extends StatelessWidget {
  const _RequestStatusCard({required this.request});

  final RentalRequest request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final quote = quoteFor(request.listing, request.start, request.end);
    final statusStyle = _statusPresentation(request.status, colors);

    return Card(
      margin: const EdgeInsetsDirectional.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsetsDirectional.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        request.listing.name,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        request.listing.commune,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: statusStyle.background,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        statusStyle.icon,
                        size: 16,
                        color: statusStyle.foreground,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        statusStyle.label,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: statusStyle.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${formatDateRange(request.start, request.end)} · '
              '${quote.days} ${quote.days == 1 ? 'day' : 'days'} · '
              '${formatDzd(quote.totalDzd)}',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 6),
            Text(
              request.activity,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              statusStyle.helper,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

({
  String label,
  String helper,
  IconData icon,
  Color background,
  Color foreground,
})
_statusPresentation(RequestStatus status, ColorScheme colors) {
  switch (status) {
    case RequestStatus.pending:
      return (
        label: 'Pending',
        helper: 'Waiting for host decision. Dates are not reserved yet.',
        icon: Icons.schedule,
        background: colors.secondaryContainer,
        foreground: colors.onSecondaryContainer,
      );
    case RequestStatus.accepted:
      return (
        label: 'Accepted',
        helper: 'Host accepted your request.',
        icon: Icons.check_circle_outline,
        background: colors.primaryContainer,
        foreground: colors.onPrimaryContainer,
      );
    case RequestStatus.declined:
      return (
        label: 'Declined',
        helper: 'Host declined this request.',
        icon: Icons.cancel_outlined,
        background: colors.errorContainer,
        foreground: colors.onErrorContainer,
      );
  }
}
