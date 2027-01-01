import 'package:flutter/material.dart';

import '../../explore/listing_presentation.dart';
import '../../../shared/marketplace.dart';
import 'booking_copy.dart';

class ListingSummary extends StatelessWidget {
  const ListingSummary(this.listing, {super.key});
  final Listing listing;
  @override
  Widget build(BuildContext context) => Card.outlined(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox.square(
              dimension: 72,
              child: ListingVisual(
                presentation: ListingPresentation.forListing(listing),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  listing.name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(listing.commune),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class PriceBreakdown extends StatelessWidget {
  const PriceBreakdown({
    super.key,
    required this.days,
    required this.rate,
    required this.fee,
    required this.total,
  });
  final int days, rate, fee, total;
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    Widget line(String label, int amount, {bool bold = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 12,
        children: [
          Text(label, style: bold ? theme.textTheme.titleMedium : null),
          Text(
            context.money(amount),
            style: bold
                ? theme.textTheme.titleLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  )
                : null,
          ),
        ],
      ),
    );
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            line('$days × ${context.money(rate)}', days * rate),
            line(context.tr('Service fee (10%)', 'رسوم الخدمة (10%)'), fee),
            const Divider(),
            line(
              context.tr('Estimated total', 'المجموع التقديري'),
              total,
              bold: true,
            ),
          ],
        ),
      ),
    );
  }
}

class BookingHint extends StatelessWidget {
  const BookingHint(this.message, {super.key, this.warning = false});
  final String message;
  final bool warning;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: warning ? const Color(0xfffff1d7) : const Color(0xffe7f1eb),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            warning ? Icons.warning_amber_rounded : Icons.info_outline,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(message)),
        ],
      ),
    ),
  );
}
