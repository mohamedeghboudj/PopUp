import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../../shared/marketplace.dart';
import 'request_rules.dart';

const _paper = Color(0xFFFAFAF7);
const _ink = Color(0xFF172D28);
const _muted = Color(0xFF5C6D66);
const _teal = Color(0xFF106B56);
const _softTeal = Color(0xFFE7F1EB);
const _line = Color(0xFFDCE3DC);
const _amberSoft = Color(0xFFFFF1D7);
const _amber = Color(0xFF825700);
const _redSoft = Color(0xFFFFF0EC);
const _red = Color(0xFFAB312B);

/// Renter-facing list of submitted rental requests and their live host status.
class RequestsView extends StatelessWidget {
  const RequestsView({required this.requests, super.key});
  final List<RentalRequest> requests;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return ColoredBox(
      color: _paper,
      child: requests.isEmpty
          ? SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 48, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.today, size: 36, color: _ink),
                  const SizedBox(height: 16),
                  Text(
                    l10n.requestsEmptyTitle,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.requestsEmptyBody,
                    style: theme.textTheme.bodyLarge?.copyWith(color: _muted),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 24, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.requestsHeading,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: _ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  for (final request in requests)
                    _RequestStatusCard(request: request),
                  const SizedBox(height: 4),
                  Text(
                    l10n.requestsFooter,
                    style: theme.textTheme.bodyMedium?.copyWith(color: _muted),
                  ),
                ],
              ),
            ),
    );
  }
}

class _RequestStatusCard extends StatelessWidget {
  const _RequestStatusCard({required this.request});

  final RentalRequest request;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final quote = quoteFor(request.listing, request.start, request.end);
    final statusStyle = _statusPresentation(l10n, request.status);
    final isEquipment = request.listing.id == 'projector';
    final sameDay = request.start == request.end;
    final dates = sameDay
        ? l10n.requestDate(request.start)
        : l10n.requestDates(request.start, request.end);

    return Container(
      margin: const EdgeInsetsDirectional.only(bottom: 16),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            decoration: BoxDecoration(
              color: statusStyle.background,
              borderRadius: BorderRadius.circular(99),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(statusStyle.icon, size: 15, color: statusStyle.foreground),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    statusStyle.label,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: statusStyle.foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            constraints: const BoxConstraints(minHeight: 108),
            padding: const EdgeInsetsDirectional.all(8),
            width: double.infinity,
            decoration: BoxDecoration(
              color: _softTeal,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isEquipment
                      ? Icons.videocam_outlined
                      : Icons.storefront_outlined,
                  size: 36,
                  color: _teal,
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.requestLocation(request.listing.commune),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: _teal,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            request.listing.name,
            style: theme.textTheme.titleMedium?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.requestSummary(dates, l10n.requestDuration(quote.days)),
            style: theme.textTheme.bodyLarge?.copyWith(color: _muted),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.requestTotal(quote.totalDzd),
            style: theme.textTheme.bodyLarge?.copyWith(
              color: _ink,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            request.activity,
            style: theme.textTheme.bodyMedium?.copyWith(color: _ink),
          ),
          const SizedBox(height: 8),
          Text(
            statusStyle.helper,
            style: theme.textTheme.bodyMedium?.copyWith(color: _muted),
          ),
        ],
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
_statusPresentation(AppLocalizations l10n, RequestStatus status) {
  switch (status) {
    case RequestStatus.pending:
      return (
        label: l10n.statusPending,
        helper: l10n.helperPending,
        icon: Icons.schedule,
        background: _amberSoft,
        foreground: _amber,
      );
    case RequestStatus.accepted:
      return (
        label: l10n.statusAccepted,
        helper: l10n.helperAccepted,
        icon: Icons.check_circle_outline,
        background: _softTeal,
        foreground: _teal,
      );
    case RequestStatus.declined:
      return (
        label: l10n.statusDeclined,
        helper: l10n.helperDeclined,
        icon: Icons.cancel_outlined,
        background: _redSoft,
        foreground: _red,
      );
  }
}
