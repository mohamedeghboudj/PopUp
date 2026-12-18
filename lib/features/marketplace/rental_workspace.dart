import 'package:flutter/material.dart';

import '../../core/connected/rental_api.dart';

/// Shared entry point for the account shell. The booking PR owns the body.
/// Mount with a fresh key per uid and workspace. Tab 0 is inventory, 1 is inbox.
class RentalWorkspace extends StatelessWidget {
  const RentalWorkspace({
    super.key,
    required this.account,
    required this.workspace,
    required this.api,
    required this.tab,
  });
  final Account account;
  final Workspace workspace;
  final RentalApi api;
  final int tab;
  @override
  Widget build(BuildContext context) {
    if (!account.roles.contains(workspace)) return const SizedBox.shrink();
    final labels = workspace == Workspace.renter
        ? const ['Explore', 'My Requests']
        : const ['My Listings', 'Incoming Requests'];
    // Temporary integration surface until #6 supplies the connected screens.
    return Center(child: Text(labels[tab]));
  }
}
