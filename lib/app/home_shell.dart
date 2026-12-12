import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/services/pilot_messaging_service.dart';
import '../features/explore/explore_page.dart';
import '../features/host/host_page.dart';
import '../features/requests/requests_page.dart';
import '../l10n/generated/app_localizations.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, this.messaging});
  final PilotMessagingService? messaging;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  bool _showOptIn = true;
  bool _enabling = false;
  bool _canCopy = false;
  StreamSubscription<PilotNotice>? _foregroundSub;
  StreamSubscription<PilotNotice>? _openedSub;
  final _seenForeground = <String>{};
  final _seenOpened = <String>{};

  @override
  void initState() {
    super.initState();
    final messaging = widget.messaging;
    if (messaging == null) return;
    _foregroundSub = messaging.foreground.listen(_onForeground);
    _openedSub = messaging.opened.listen(_onOpened);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final notice = await messaging.initialNotice();
      if (!mounted || notice == null) return;
      _onOpened(notice);
    });
  }

  @override
  void dispose() {
    _foregroundSub?.cancel();
    _openedSub?.cancel();
    super.dispose();
  }

  void _onForeground(PilotNotice notice) {
    if (!mounted || notice.screen != 'requests') return;
    if (!_seenForeground.add(notice.id)) return;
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

  void _onOpened(PilotNotice notice) {
    if (!mounted || notice.screen != 'requests') return;
    if (!_seenOpened.add(notice.id)) return;
    _goToRequests();
  }

  void _goToRequests() {
    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.popUntil(
      (route) =>
          route.isFirst || route.popDisposition == RoutePopDisposition.doNotPop,
    );
    if (navigator.canPop()) return;
    setState(() => tab = 1);
  }

  Future<void> _optIn() async {
    final messaging = widget.messaging;
    if (messaging == null || _enabling) return;
    setState(() => _enabling = true);
    final granted = await messaging.requestPermission();
    if (!mounted) return;
    setState(() {
      _enabling = false;
      _showOptIn = false;
      _canCopy = granted && kDebugMode;
    });
    final l10n = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    if (!granted) {
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.pilotPermissionDenied)),
      );
    }
  }

  Future<void> _copyTestId() async {
    final id = await widget.messaging?.tokenForDeviceTest();
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    if (id != null) await Clipboard.setData(ClipboardData(text: id));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(id == null ? l10n.pilotCopyFailed : l10n.pilotCopied),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(
        title: const Text('PopUp'),
        actions: [
          if (_canCopy)
            IconButton(
              tooltip: l10n.pilotCopyToken,
              icon: const Icon(Icons.copy),
              onPressed: _copyTestId,
            ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (widget.messaging != null && _showOptIn)
              MaterialBanner(
                content: Text(l10n.pilotOptInBody),
                actions: [
                  TextButton(
                    key: const Key('pilotOptInAction'),
                    onPressed: _enabling ? null : _optIn,
                    child: Text(l10n.pilotOptInAction),
                  ),
                  TextButton(
                    key: const Key('pilotOptInDismiss'),
                    onPressed: _enabling
                        ? null
                        : () => setState(() => _showOptIn = false),
                    child: Text(l10n.pilotOptInDismiss),
                  ),
                ],
              ),
            Expanded(
              child: IndexedStack(
                index: tab,
                children: const [ExplorePage(), RequestsPage(), HostPage()],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (value) => setState(() => tab = value),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.search),
            label: l10n.exploreTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.event_note),
            label: l10n.requestsTab,
          ),
          NavigationDestination(
            icon: const Icon(Icons.storefront),
            label: l10n.hostTab,
          ),
        ],
      ),
    );
  }
}
