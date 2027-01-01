import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/connected/rental_api.dart';
import '../../core/services/pilot_messaging_service.dart';
import '../../l10n/generated/app_localizations.dart';
import '../marketplace/rental_workspace.dart';
import 'notice_inbox.dart';
import 'session_cubit.dart';

class WorkspaceShell extends StatefulWidget {
  const WorkspaceShell({
    super.key,
    required this.account,
    required this.workspace,
    required this.api,
    required this.notices,
    this.messaging,
  });
  final Account account;
  final Workspace workspace;
  final RentalApi api;
  final NoticeInbox notices;
  final PilotMessagingService? messaging;

  @override
  State<WorkspaceShell> createState() => _WorkspaceShellState();
}

class _WorkspaceShellState extends State<WorkspaceShell> {
  final _tab = ValueNotifier<int>(0);
  final _nav = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    widget.notices.addListener(_drain);
    WidgetsBinding.instance.addPostFrameCallback((_) => _drain());
  }

  @override
  void dispose() {
    widget.notices.removeListener(_drain);
    _tab.dispose();
    super.dispose();
  }

  void _drain() {
    if (!mounted) return;
    final n = widget.notices;
    if (n.takeOpen()) _goToRequests();
    if (n.takeForeground()) _showForeground();
  }

  void _goToRequests() {
    if (!mounted) return;
    // Preserve an open form or confirmation while selecting its return tab.
    _tab.value = 1;
  }

  void _showForeground() {
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.pilotNoticeForeground),
          action: SnackBarAction(
            label: l10n.pilotNoticeView,
            onPressed: _goToRequests,
          ),
        ),
      );
  }

  Future<void> _optIn() async {
    final m = widget.messaging;
    final n = widget.notices;
    if (m == null || n.enabling) return;
    n.enabling = true;
    n.changed();
    final granted = await m.requestPermission();
    n.enabling = false;
    n.consentDone = true;
    n.canCopy = granted && kDebugMode;
    if (!mounted) return;
    n.changed();
    if (granted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(l10n.pilotPermissionDenied)));
  }

  Future<void> _copyTestId() async {
    final id = await widget.messaging?.tokenForDeviceTest();
    if (!mounted) return;
    if (id != null) await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(id == null ? l10n.pilotCopyFailed : l10n.pilotCopied),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SessionCubit>();
    // The inner Navigator drops private routes when this shell is replaced
    // (new uid or workspace gives a new key at the gate).
    return NavigatorPopHandler<Object?>(
      onPopWithResult: (result) => _nav.currentState?.maybePop(),
      child: Navigator(
        key: _nav,
        onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (ctx) => ListenableBuilder(
            listenable: Listenable.merge([_tab, widget.notices]),
            builder: (ctx, _) => _scaffold(ctx, cubit),
          ),
        ),
      ),
    );
  }

  Widget _scaffold(BuildContext context, SessionCubit cubit) {
    final l10n = AppLocalizations.of(context)!;
    final n = widget.notices;
    final renter = widget.workspace == Workspace.renter;
    final other = renter ? Workspace.host : Workspace.renter;
    final hasOther = widget.account.roles.contains(other);
    final labels = renter
        ? [l10n.navExplore, l10n.navMyRequests]
        : [l10n.navMyListings, l10n.navIncoming];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          renter ? l10n.workspaceRenter : l10n.workspaceHost,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (n.canCopy)
            IconButton(
              tooltip: l10n.pilotCopyToken,
              icon: const Icon(Icons.copy),
              onPressed: _copyTestId,
            ),
          PopupMenuButton<String>(
            tooltip: l10n.accountMenu,
            icon: const Icon(Icons.account_circle),
            onSelected: (v) async {
              switch (v) {
                case 'switch':
                  await cubit.switchTo(other);
                case 'add':
                  await cubit.enable(other);
                case 'refresh':
                  await cubit.refreshProfile();
                case 'lang':
                  await _pickLanguage(context, cubit);
                case 'out':
                  await cubit.signOut();
              }
            },
            itemBuilder: (_) => [
              if (hasOther)
                PopupMenuItem(value: 'switch', child: Text(l10n.accountSwitch))
              else
                PopupMenuItem(
                  value: 'add',
                  child: Text(
                    renter ? l10n.accountAddHost : l10n.accountAddRenter,
                  ),
                ),
              PopupMenuItem(
                value: 'refresh',
                child: Text(
                  Directionality.of(context) == TextDirection.rtl
                      ? 'تحديث الحساب'
                      : 'Refresh account',
                ),
              ),
              PopupMenuItem(value: 'lang', child: Text(l10n.accountLanguage)),
              PopupMenuItem(value: 'out', child: Text(l10n.accountSignOut)),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.messaging != null && !n.consentDone)
              MaterialBanner(
                content: Text(l10n.pilotOptInBody),
                actions: [
                  TextButton(
                    key: const Key('pilotOptInAction'),
                    onPressed: n.enabling ? null : _optIn,
                    child: Text(l10n.pilotOptInAction),
                  ),
                  TextButton(
                    key: const Key('pilotOptInDismiss'),
                    onPressed: n.enabling
                        ? null
                        : () {
                            n.consentDone = true;
                            n.changed();
                          },
                    child: Text(l10n.pilotOptInDismiss),
                  ),
                ],
              ),
            Expanded(
              child: RentalWorkspace(
                key: ValueKey((widget.account.uid, widget.workspace)),
                account: widget.account,
                workspace: widget.workspace,
                api: widget.api,
                tab: _tab.value,
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab.value,
        onDestinationSelected: (i) => _tab.value = i,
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
    );
  }

  Future<void> _pickLanguage(BuildContext context, SessionCubit cubit) async {
    final l10n = AppLocalizations.of(context)!;
    final code = await showDialog<String>(
      context: context,
      useRootNavigator: false,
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
              child: Row(
                children: [
                  Expanded(child: Text(label)),
                  if (cubit.state.language == c) const Icon(Icons.check),
                ],
              ),
            ),
        ],
      ),
    );
    if (code == null || !mounted) return;
    await cubit.setLanguage(code);
  }
}
