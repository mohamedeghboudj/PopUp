import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/connected/rental_api.dart';
import '../../core/services/pilot_messaging_service.dart';
import '../../l10n/generated/app_localizations.dart';
import '../marketplace/rental_workspace.dart';
import 'session_cubit.dart';

class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({
    super.key,
    required this.account,
    required this.workspace,
    required this.api,
    this.messaging,
  });
  final Account account;
  final Workspace workspace;
  final RentalApi api;
  final PilotMessagingService? messaging;

  @override
  State<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends State<WorkspaceShell> {
  int _tab = 0;

  @override
  void didUpdateWidget(WorkspaceShell old) {
    super.didUpdateWidget(old);
    if (old.workspace != widget.workspace) _tab = 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cubit = context.read<SessionCubit>();
    final renter = widget.workspace == Workspace.renter;
    final other = renter ? Workspace.host : Workspace.renter;
    final hasOther = widget.account.roles.contains(other);

    final labels = renter
        ? [l10n.navExplore, l10n.navMyRequests]
        : [l10n.navMyListings, l10n.navIncoming];

    return Navigator(
      key: ValueKey((widget.account.uid, widget.workspace)),
      onGenerateRoute: (_) => MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(renter ? l10n.workspaceRenter : l10n.workspaceHost),
            actions: [
              PopupMenuButton<String>(
                tooltip: l10n.accountMenu,
                icon: const Icon(Icons.account_circle),
                onSelected: (v) async {
                  switch (v) {
                    case 'switch':
                      await cubit.switchTo(other);
                    case 'add':
                      await cubit.enable(other);
                    case 'lang':
                      await _pickLanguage(context, cubit);
                    case 'out':
                      await cubit.signOut();
                  }
                },
                itemBuilder: (_) => [
                  if (hasOther)
                    PopupMenuItem(
                      value: 'switch',
                      child: Text(l10n.accountSwitch),
                    )
                  else
                    PopupMenuItem(
                      value: 'add',
                      child: Text(
                        renter ? l10n.accountAddHost : l10n.accountAddRenter,
                      ),
                    ),
                  PopupMenuItem(
                    value: 'lang',
                    child: Text(l10n.accountLanguage),
                  ),
                  PopupMenuItem(value: 'out', child: Text(l10n.accountSignOut)),
                ],
              ),
            ],
          ),
          body: SafeArea(
            child: RentalWorkspace(
              key: ValueKey((widget.account.uid, widget.workspace)),
              account: widget.account,
              workspace: widget.workspace,
              api: widget.api,
              tab: _tab,
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: [
              NavigationDestination(
                icon: Icon(renter ? Icons.search : Icons.storefront),
                label: labels[0],
              ),
              NavigationDestination(
                icon: const Icon(Icons.event_note),
                label: labels[1],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _pickLanguage(BuildContext context, SessionCubit cubit) async {
    final l10n = AppLocalizations.of(context)!;
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: Text(l10n.accountLanguage),
        children: [
          for (final (c, label) in [
            ('system', l10n.languageSystem),
            ('en', l10n.languageEnglish),
            ('ar', l10n.languageArabic),
          ])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(ctx, c),
              child: Text(label),
            ),
        ],
      ),
    );
    if (code == null || !context.mounted) return;
    await cubit.setLanguage(code);
  }
}
