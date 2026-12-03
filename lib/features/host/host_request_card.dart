import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Inclusive rental dates, e.g. "11 Jun 2030", "14–15 Nov 2030".
String formatRentalDates(DateTime start, DateTime end) {
  final s = '${start.day} ${_months[start.month - 1]}';
  final e = '${end.day} ${_months[end.month - 1]}';
  if (start.year == end.year && start.month == end.month) {
    return start.day == end.day
        ? '$s ${start.year}'
        : '${start.day}–${end.day} ${_months[end.month - 1]} ${end.year}';
  }
  if (start.year == end.year) return '$s – $e ${end.year}';
  return '$s ${start.year} – $e ${end.year}';
}

String formatDzd(int value) {
  final digits = value.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return '$buf DZD';
}

class HostRequestCard extends StatelessWidget {
  const HostRequestCard({required this.request, super.key});

  final RentalRequest request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final listing = request.listing;
    final pending = request.status == RequestStatus.pending;

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _StatusPill(status: request.status),
            const SizedBox(height: 12),
            Text(request.activity, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              '${listing.name} · ${listing.commune}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              formatRentalDates(request.start, request.end),
              style: theme.textTheme.bodyLarge,
            ),
            Text(
              '${formatDzd(listing.dailyDzd)}/day',
              style: theme.textTheme.bodyLarge,
            ),
            if (pending) ...[
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  FilledButton(
                    key: ValueKey('host-accept-${listing.id}'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(120, 52),
                    ),
                    onPressed: () => _confirmDecision(
                      context,
                      request,
                      RequestStatus.accepted,
                    ),
                    child: const Text('Accept'),
                  ),
                  OutlinedButton(
                    key: ValueKey('host-decline-${listing.id}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(120, 52),
                    ),
                    onPressed: () => _confirmDecision(
                      context,
                      request,
                      RequestStatus.declined,
                    ),
                    child: const Text('Decline'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, bg, fg) = switch (status) {
      RequestStatus.pending => (
        'Pending',
        scheme.tertiaryContainer,
        scheme.onTertiaryContainer,
      ),
      RequestStatus.accepted => (
        'Accepted',
        scheme.primaryContainer,
        scheme.onPrimaryContainer,
      ),
      RequestStatus.declined => (
        'Declined',
        scheme.errorContainer,
        scheme.onErrorContainer,
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(color: fg),
      ),
    );
  }
}

Future<void> _confirmDecision(
  BuildContext context,
  RentalRequest request,
  RequestStatus decision,
) async {
  final accept = decision == RequestStatus.accepted;
  final dates = formatRentalDates(request.start, request.end);

  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(accept ? 'Accept request?' : 'Decline request?'),
      content: Text(
        '${request.listing.name}\n$dates\n\n'
        '${accept ? 'The renter will see this request as accepted. No payment is collected in the demo.' : 'The renter will see this request as declined.'}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const ValueKey('host-confirm'),
          style: accept
              ? null
              : FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                  foregroundColor: Theme.of(ctx).colorScheme.onError,
                ),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(accept ? 'Accept' : 'Decline'),
        ),
      ],
    ),
  );

  if (ok != true || !context.mounted) return;
  context.read<MarketplaceCubit>().decide(request.listing.id, decision);
}
