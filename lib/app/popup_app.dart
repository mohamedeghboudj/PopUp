import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../l10n/generated/app_localizations.dart';
import 'home_shell.dart';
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
      home: const HomeShell(),
    ),
  );
}
