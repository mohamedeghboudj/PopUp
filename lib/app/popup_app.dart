import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../core/database/rental_database.dart';
import '../features/requests/data/rental_request_store.dart';
import '../features/requests/data/sqlite_rental_request_store.dart';
import '../l10n/generated/app_localizations.dart';
import '../shared/marketplace.dart';
import 'home_shell.dart';

class PopUpApp extends StatelessWidget {
  const PopUpApp({this.store, super.key});

  final RentalRequestStore? store;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) =>
        MarketplaceCubit(store ?? SqliteRentalRequestStore(RentalDatabase()))
          ..load(),
    child: MaterialApp(
      title: 'PopUp',
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff106b56)),
        useMaterial3: true,
      ),
      home: const HomeShell(),
    ),
  );
}
