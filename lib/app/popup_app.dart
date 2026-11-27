import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../features/explore/explore_page.dart';
import '../features/host/host_page.dart';
import '../features/requests/requests_page.dart';
import '../shared/marketplace.dart';

class PopUpApp extends StatelessWidget {
  const PopUpApp({super.key});
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => MarketplaceCubit(),
    child: MaterialApp(
      title: 'PopUp',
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
      destinations: const [
        NavigationDestination(icon: Icon(Icons.search), label: 'Explore'),
        NavigationDestination(icon: Icon(Icons.event_note), label: 'Requests'),
        NavigationDestination(icon: Icon(Icons.storefront), label: 'Host'),
      ],
    ),
  );
}
