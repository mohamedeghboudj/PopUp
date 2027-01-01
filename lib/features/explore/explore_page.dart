import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../../core/config/demo_config.dart';
import '../../shared/marketplace.dart';
import 'data/catalog_repository.dart';
import 'data/http_catalog_repository.dart';
import 'logic/catalog_cubit.dart';
import 'listing_details_page.dart';
import 'listing_presentation.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key, this.repository, this.onRequest, this.hostIds});
  final ValueChanged<Listing>? onRequest;
  final Set<String>? hostIds;
  final CatalogRepository? repository;
  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  http.Client? client;
  late final CatalogCubit catalog;

  @override
  void initState() {
    super.initState();
    var source = widget.repository;
    if (source == null && catalogApiBaseUrl.isNotEmpty) {
      client = http.Client();
      source = HttpCatalogRepository(client!, Uri.parse(catalogApiBaseUrl));
    }
    catalog = CatalogCubit(source)..refresh();
  }

  @override
  void dispose() {
    catalog.close();
    client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<CatalogCubit, CatalogState>(
    bloc: catalog,
    builder: (context, state) => ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      children: [
        Text(
          widget.hostIds == null
              ? 'Rent by the day'
              : (Directionality.of(context) == TextDirection.rtl
                    ? 'عروضي'
                    : 'My listings'),
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 4),
        if (widget.hostIds == null)
          const Text('Spaces and equipment in Algiers'),
        const SizedBox(height: 16),
        if (state.phase == CatalogPhase.loading)
          const LinearProgressIndicator(semanticsLabel: 'Loading listings'),
        if (state.phase == CatalogPhase.unavailable)
          const Text('Catalogue unavailable. Showing offline examples.'),
        if (state.phase == CatalogPhase.ready && state.listings.isEmpty)
          const Text('No listings available. Check again later.'),
        if (state.phase == CatalogPhase.ready ||
            state.phase == CatalogPhase.unavailable)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: catalog.refresh,
              icon: const Icon(Icons.refresh),
              label: Text(
                state.phase == CatalogPhase.unavailable
                    ? 'Retry'
                    : 'Refresh listings',
              ),
            ),
          ),
        if (widget.hostIds?.isEmpty == true)
          Text(
            Directionality.of(context) == TextDirection.rtl
                ? 'لا توجد عروض مرتبطة بحسابك بعد.'
                : 'No listings have been assigned to your account yet.',
          ),
        for (final listing in state.listings)
          if (widget.hostIds?.contains(listing.id) ?? true)
            _ListingCard(
              listing: listing,
              onRequest: widget.onRequest,
              host: widget.hostIds != null,
            ),
      ],
    ),
  );
}

class _ListingCard extends StatelessWidget {
  const _ListingCard({
    required this.listing,
    this.onRequest,
    required this.host,
  });
  final ValueChanged<Listing>? onRequest;
  final bool host;
  final Listing listing;
  @override
  Widget build(BuildContext context) {
    final look = ListingPresentation.forListing(listing);
    final theme = Theme.of(context);
    return Card.outlined(
      margin: const EdgeInsets.only(bottom: 16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => ListingDetailsPage(
              listing: listing,
              onRequest: onRequest,
              host: host,
            ),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListingVisual(presentation: look),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    look.category,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          listing.name,
                          style: theme.textTheme.titleLarge,
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                  Text(
                    '${listing.commune}, Algiers',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    dailyRate(context, listing),
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
