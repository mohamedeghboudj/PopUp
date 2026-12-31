import 'package:flutter/material.dart';

import '../../shared/marketplace.dart';
import '../requests/request_action.dart';
import 'listing_presentation.dart';

class ListingDetailsPage extends StatelessWidget {
  const ListingDetailsPage({
    required this.listing,
    this.onRequest,
    this.host = false,
    super.key,
  });
  final ValueChanged<Listing>? onRequest;
  final bool host;
  final Listing listing;

  @override
  Widget build(BuildContext context) {
    final look = ListingPresentation.forListing(listing);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('${look.category} details')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: ListingVisual(presentation: look),
                  ),
                  const SizedBox(height: 16),
                  Text(listing.name, style: theme.textTheme.headlineMedium),
                  Text('${listing.commune}, Algiers'),
                  const SizedBox(height: 8),
                  Text(
                    dailyRate(context, listing),
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  if (look.facts.isNotEmpty) ...[
                    const Divider(height: 32),
                    Text('What’s included', style: theme.textTheme.titleMedium),
                    for (final fact in look.facts)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(fact),
                      ),
                  ],
                  if (look.rules.isNotEmpty) ...[
                    const Divider(height: 32),
                    Text(
                      'Before you request',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(look.rules),
                  ],
                ],
              ),
            ),
            if (!host) const Divider(height: 1),
            if (!host)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: onRequest == null
                        ? RequestAction(listing: listing)
                        : FilledButton(
                            onPressed: () => onRequest!(listing),
                            child: Text(
                              Directionality.of(context) == TextDirection.rtl
                                  ? 'طلب الإيجار'
                                  : 'Request rental',
                            ),
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
