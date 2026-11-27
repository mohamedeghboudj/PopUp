import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../shared/marketplace.dart';

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key});
  @override
  Widget build(BuildContext context) =>
      BlocBuilder<MarketplaceCubit, List<RentalRequest>>(
        builder: (context, requests) => requests.isEmpty
            ? const Center(
                child: Text('Your rental requests will appear here.'),
              )
            : ListView(
                children: [
                  for (final r in requests)
                    ListTile(
                      title: Text(r.listing.name),
                      subtitle: Text('Status: ${r.status.name}'),
                    ),
                ],
              ),
      );
}
