import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/connected/rental_api.dart';
import '../explore/explore_page.dart';
import 'connected/booking_cache.dart';
import 'connected/booking_cubit.dart';
import 'connected/booking_inbox.dart';
import 'connected/connected_request_form.dart';

/// One verified account and role own both tabs. Changing either drops the Cubit.
class RentalWorkspace extends StatefulWidget {
  const RentalWorkspace({
    super.key,
    required this.account,
    required this.workspace,
    required this.api,
    required this.tab,
    this.cache,
  });
  final Account account;
  final Workspace workspace;
  final RentalApi api;
  final int tab;
  final BookingCache? cache;
  @override
  State<RentalWorkspace> createState() => _RentalWorkspaceState();
}

class _RentalWorkspaceState extends State<RentalWorkspace> {
  BookingCubit? cubit;
  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    if (!widget.account.roles.contains(widget.workspace)) return;
    cubit = BookingCubit(
      account: widget.account,
      workspace: widget.workspace,
      api: widget.api,
      cache: widget.cache ?? BookingCache(),
    )..refresh();
  }

  @override
  void didUpdateWidget(RentalWorkspace old) {
    super.didUpdateWidget(old);
    if (old.account.uid != widget.account.uid ||
        old.workspace != widget.workspace ||
        old.api != widget.api ||
        (cubit != null) != widget.account.roles.contains(widget.workspace)) {
      cubit?.close();
      cubit = null;
      _start();
    } else if (widget.tab == 1 && old.tab != 1) {
      cubit?.refresh();
    }
  }

  @override
  void dispose() {
    cubit?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = cubit;
    if (current == null) return const SizedBox.shrink();
    return BlocProvider.value(
      value: current,
      child: IndexedStack(
        index: widget.tab,
        children: [
          ExplorePage(
            hostIds: widget.workspace == Workspace.host
                ? widget.account.ownedListingIds
                : null,
            onRequest: (listing) {
              if (!mounted || current.isClosed) return;
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => BlocProvider.value(
                    value: current,
                    child: ConnectedRequestForm(listing: listing),
                  ),
                ),
              );
            },
          ),
          BookingInbox(workspace: widget.workspace),
        ],
      ),
    );
  }
}
