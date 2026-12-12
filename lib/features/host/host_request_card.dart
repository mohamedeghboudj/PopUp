import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';
import '../requests/request_rules.dart' show formatDateRange, formatDzd;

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
            Text(
              listing.name,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              listing.commune,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              formatDateRange(request.start, request.end),
              style: theme.textTheme.bodyLarge,
            ),
            Text(
              '${formatDzd(listing.dailyDzd)}/day',
              style: theme.textTheme.bodyLarge,
            ),
            const Divider(height: 24),
            Text('Planned activity', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            Text(request.activity, style: theme.textTheme.bodyLarge),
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
  await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) =>
        _ConfirmDecisionDialog(request: request, decision: decision),
  );
}

class _ConfirmDecisionDialog extends StatefulWidget {
  const _ConfirmDecisionDialog({required this.request, required this.decision});

  final RentalRequest request;
  final RequestStatus decision;

  @override
  State<_ConfirmDecisionDialog> createState() => _ConfirmDecisionDialogState();
}

class _ConfirmDecisionDialogState extends State<_ConfirmDecisionDialog> {
  bool _saving = false;
  String? _error;

  Future<void> _confirm() async {
    if (_saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });

    final result = await context.read<MarketplaceCubit>().decide(
      widget.request.listing.id,
      widget.decision,
    );
    if (!mounted) return;
    if (result.succeeded) {
      Navigator.pop(context, true);
    } else if (result.failure == RentalFailure.conflict) {
      Navigator.pop(context, false);
    } else {
      setState(() {
        _saving = false;
        _error = switch (result.failure!) {
          RentalFailure.conflict => 'This request was already decided.',
          RentalFailure.invalid => 'Invalid host decision.',
          RentalFailure.duplicate => 'Duplicate request state.',
          RentalFailure.storage =>
            'Could not save your decision locally. Try again.',
        };
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final accept = widget.decision == RequestStatus.accepted;
    final dates = formatDateRange(widget.request.start, widget.request.end);

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        scrollable: true,
        title: Text(accept ? 'Accept request?' : 'Decline request?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.request.listing.name}\n$dates\n\n'
              '${accept ? 'The renter will see this request as accepted. No payment is collected in the demo.' : 'The renter will see this request as declined.'}',
            ),
            if (_saving) ...[
              const SizedBox(height: 16),
              const LinearProgressIndicator(),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.error),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: _saving ? null : () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const ValueKey('host-confirm'),
            style: accept
                ? null
                : FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.error,
                    foregroundColor: Theme.of(context).colorScheme.onError,
                  ),
            onPressed: _saving ? null : _confirm,
            child: Text(accept ? 'Accept' : 'Decline'),
          ),
        ],
      ),
    );
  }
}
