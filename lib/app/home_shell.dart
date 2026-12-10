import 'package:flutter/material.dart';

import '../features/explore/explore_page.dart';
import '../features/host/host_page.dart';
import '../features/requests/requests_page.dart';
import '../l10n/generated/app_localizations.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('PopUp')),
    body: SafeArea(
      child: IndexedStack(
        index: tab,
        children: const [ExplorePage(), RequestsPage(), HostPage()],
      ),
    ),
    bottomNavigationBar: NavigationBar(
      selectedIndex: tab,
      onDestinationSelected: (value) => setState(() => tab = value),
      destinations: [
        NavigationDestination(
          icon: const Icon(Icons.search),
          label: AppLocalizations.of(context)!.exploreTab,
        ),
        NavigationDestination(
          icon: const Icon(Icons.event_note),
          label: AppLocalizations.of(context)!.requestsTab,
        ),
        NavigationDestination(
          icon: const Icon(Icons.storefront),
          label: AppLocalizations.of(context)!.hostTab,
        ),
      ],
    ),
  );
}
