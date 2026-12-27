import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../../core/config/demo_config.dart';
import '../../core/connected/rental_api.dart';
import '../../core/services/pilot_messaging_service.dart';
import '../../l10n/generated/app_localizations.dart';
import 'account_gate.dart';
import 'account_preferences.dart';
import 'identity.dart';
import 'session_cubit.dart';

class ConnectedApp extends StatefulWidget {
  const ConnectedApp({
    super.key,
    this.messaging,
    this.identity,
    this.preferences,
    this.apiFactory,
  });
  final PilotMessagingService? messaging;
  final Identity? identity;
  final AccountPreferences? preferences;

  /// Tests inject a fixture API; production builds the HTTPS adapter.
  final RentalApi Function(String uid)? apiFactory;

  @override
  State<ConnectedApp> createState() => _ConnectedAppState();
}

class _ConnectedAppState extends State<ConnectedApp> {
  SessionCubit? _cubit;
  http.Client? _client;
  Object? _initError;
  late final Identity _identity = widget.identity ?? GoogleIdentity();

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    setState(() => _initError = null);
    try {
      if (widget.identity == null && Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
      final cubit = SessionCubit(
        identity: _identity,
        preferences: widget.preferences ?? AccountPreferences(),
        apiFor: _apiFor,
      );
      if (!mounted) {
        await cubit.close();
        return;
      }
      setState(() => _cubit = cubit);
      await cubit.start();
    } catch (_) {
      if (mounted) setState(() => _initError = 'init');
    }
  }

  RentalApi _apiFor(String uid) {
    final factory = widget.apiFactory;
    if (factory != null) return factory(uid);
    _client?.close();
    final client = _client = http.Client();
    return HttpRentalApi(
      Uri.parse(catalogApiBaseUrl),
      client,
      () => _identity.tokenFor(uid),
    );
  }

  @override
  void dispose() {
    _cubit?.close();
    _client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) {
      return _shell(
        null,
        _initError == null
            ? const Scaffold(body: Center(child: CircularProgressIndicator()))
            : Scaffold(
                body: Center(
                  child: FilledButton(
                    onPressed: _boot,
                    child: const Text('Retry'),
                  ),
                ),
              ),
      );
    }
    return BlocProvider.value(
      value: cubit,
      child: BlocBuilder<SessionCubit, SessionState>(
        builder: (context, s) => _shell(
          s.language,
          AccountGate(messaging: widget.messaging, apiFor: _apiFor),
        ),
      ),
    );
  }

  Widget _shell(String? language, Widget home) => MaterialApp(
    title: 'PopUp',
    locale: (language == null || language == 'system')
        ? null
        : Locale(language),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff106b56)),
      useMaterial3: true,
    ),
    home: home,
  );
}
