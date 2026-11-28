import 'package:flutter/material.dart';

import '../../shared/marketplace.dart';

/// Static descriptions for the two offline listings. Prices and locations always
/// come from the listing passed to the request flow.
class ListingPresentation {
  const ListingPresentation(
    this.category,
    this.icon,
    this.facts,
    this.rules, {
    this.photo,
  });
  final String category;
  final IconData icon;
  final List<String> facts;
  final String rules;
  final String? photo;

  static const _byId = {
    'cafe': ListingPresentation(
      'Space',
      Icons.storefront_outlined,
      [
        '25 m²',
        'Up to 12 people',
        'Two tables and 12 chairs',
        'Wi-Fi and power outlets',
      ],
      'Access from 09:00 to 18:00. No cooking or amplified music. Leave the space tidy.',
      photo: 'assets/explore/cafe.jpg',
    ),
    'projector': ListingPresentation(
      'Equipment',
      Icons.connected_tv_outlined,
      ['1 unit', 'HDMI and power cables', 'Tested before pickup'],
      'Collect at 09:00 and return by 18:00. Return the projector with both cables.',
    ),
  };

  static ListingPresentation forListing(Listing listing) =>
      _byId[listing.id] ??
      const ListingPresentation('Listing', Icons.info_outline, [], '');
}

String dailyRate(BuildContext context, Listing listing) =>
    '${MaterialLocalizations.of(context).formatDecimal(listing.dailyDzd)} DZD / day';

class ListingVisual extends StatelessWidget {
  const ListingVisual({super.key, required this.presentation});
  final ListingPresentation presentation;
  @override
  Widget build(BuildContext context) {
    final photo = presentation.photo;
    if (photo != null) {
      return ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 224),
        child: AspectRatio(
          aspectRatio: 1.95,
          child: Image.asset(
            photo,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Icon(
          presentation.icon,
          size: 36,
          color: Theme.of(context).colorScheme.primary,
        ),
      ),
    );
  }
}
