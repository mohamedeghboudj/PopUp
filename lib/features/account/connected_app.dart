import 'dart:async';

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
import 'notice_inbox.dart';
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
  bool _initError = false;
  late final Identity _identity = widget.identity ?? GoogleIdentity();
  final _inbox = NoticeInbox();
  StreamSubscription<PilotNotice>? _fgSub;
  StreamSubscription<PilotNotice>? _openSub;
  StreamSubscription<SessionState>? _phaseSub;
  final _seenFg = <String>{};
  final _seenOpen = <String>{};
  SessionPhase _prev = SessionPhase.starting;

  @override
  void initState() {
    super.initState();
    _listenNotices();
    _boot();
  }

  void _listenNotices() {
    final m = widget.messaging;
    if (m == null) return;
    _fgSub = m.foreground.listen(_onForeground);
    _openSub = m.opened.listen(_onOpened);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final notice = await m.initialNotice();
      if (!mounted || notice == null) return;
      _onOpened(notice);
    });
  }

  void _onForeground(PilotNotice n) {
    if (!mounted || n.screen != 'requests') return;
    if (!_seenFg.add(n.id)) return;
    // A foreground notice means nothing before a verified session exists.
    if (_cubit?.state.phase != SessionPhase.ready) return;
    _inbox.requestForeground();
  }

  void _onOpened(PilotNotice n) {
    if (!mounted || n.screen != 'requests') return;
    if (!_seenOpen.add(n.id)) return;
    _inbox.requestOpen(); // held until a ready session consumes it
  }

  void _onPhase(SessionState s) {
    const hadSession = {
      SessionPhase.ready,
      SessionPhase.chooseWorkspace,
      SessionPhase.failed,
    };
    if (s.phase == SessionPhase.signedOut) {
      if (hadSession.contains(_prev)) _inbox.clear();
      _client?.close();
      _client = null;
    }
    _prev = s.phase;
  }

  Future<void> _boot() async {
    setState(() => _initError = false);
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
      _prev = cubit.state.phase;
      _phaseSub = cubit.stream.listen(_onPhase);
      await cubit.start();
      if (!mounted) {
        await cubit.close();
        return;
      }
      setState(() => _cubit = cubit);
    } catch (_) {
      if (mounted) setState(() => _initError = true);
    }
  }

  RentalApi _apiFor(String uid) {
    final factory = widget.apiFactory;
    if (factory != null) return factory(uid);
    _client?.close();
    final client = _client = http.Client();
    return HttpRentalApi(
      Uri.parse(catalogApiBaseUrl), // throws on a non-HTTPS origin
      client,
      () => _identity.tokenFor(uid),
    );
  }

  @override
  void dispose() {
    _fgSub?.cancel();
    _openSub?.cancel();
    _phaseSub?.cancel();
    _cubit?.close();
    _client?.close();
    _inbox.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) {
      return _app(
        null,
        _initError
            ? _InitError(onRetry: _boot)
            : const Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }
    return BlocProvider.value(
      value: cubit,
      child: BlocBuilder<SessionCubit, SessionState>(
        buildWhen: (a, b) => a.language != b.language,
        builder: (context, s) => _app(
          s.language,
          AccountGate(messaging: widget.messaging, notices: _inbox),
        ),
      ),
    );
  }

  Widget _app(String? language, Widget home) => MaterialApp(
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
      scaffoldBackgroundColor: const Color(0xfffafaf7),
      appBarTheme: const AppBarTheme(
        backgroundColor: Color(0xfffafaf7),
        foregroundColor: Color(0xff172d28),
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: Color(0xffdce3dc)),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xff106b56),
          foregroundColor: Colors.white,
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(64, 52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    ),
    home: home,
  );
}

class _InitError extends StatelessWidget {
  const _InitError({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsetsDirectional.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l10n.accountInitFailed, textAlign: TextAlign.center),
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(160, 52),
                  ),
                  onPressed: onRetry,
                  child: Text(l10n.accountRetry),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
