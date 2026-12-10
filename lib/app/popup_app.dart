import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/explore/explore_page.dart';
import '../features/host/host_page.dart';
import '../features/requests/requests_page.dart';
import '../l10n/generated/app_localizations.dart';
import '../shared/marketplace.dart';

class PopUpApp extends StatelessWidget {
  const PopUpApp({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MarketplaceCubit(),
    child: MaterialApp(
      title: 'PopUp',
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff106b56)),
        useMaterial3: true,
      ),
      home: const _Home(),
    ),
  );
}

class _Home extends StatefulWidget {
  const _Home();
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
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
