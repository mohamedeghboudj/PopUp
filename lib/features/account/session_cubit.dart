import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/connected/rental_api.dart';
import 'account_preferences.dart';
import 'identity.dart';

enum SessionPhase {
  starting,
  signedOut,
  loadingProfile,
  chooseWorkspace,
  ready,
  failed,
}

class SessionState {
  const SessionState({
    this.phase = SessionPhase.starting,
    this.account,
    this.workspace,
    this.language = 'system',
    this.errorCode,
  });
  final SessionPhase phase;
  final Account? account;
  final Workspace? workspace;
  final String language;
  final String? errorCode;
}

class SessionCubit extends Cubit<SessionState> {
  SessionCubit({
    required this.identity,
    required this.preferences,
    required this.apiFor,
  }) : super(const SessionState());

  final Identity identity;
  final AccountPreferences preferences;
  final RentalApi Function(String uid) apiFor;

  StreamSubscription<String?>? _sub;
  int _generation = 0;
  String? _uid;
  String? _apiUid;
  RentalApi? _api;
  RentalApi? get api => _api;
  void _put(
    SessionPhase phase, {
    Account? account,
    Workspace? workspace,
    String? errorCode,
  }) {
    if (isClosed) return;
    emit(
      SessionState(
        phase: phase,
        account: account,
        workspace: workspace,
        language: state.language,
        errorCode: errorCode,
      ),
    );
  }

  bool _stale(int gen) => isClosed || gen != _generation;

  Future<void> start() async {
    var language = 'system';
    try {
      language = await preferences.language();
    } catch (_) {
      /* Preferences are optional. */
    }
    if (isClosed) return;
    emit(SessionState(language: language));
    await _sub?.cancel();
    _sub = identity.changes.listen(_onUid);
  }

  Future<void> _onUid(String? uid) async {
    final gen = ++_generation;
    if (uid != _uid) {
      _api = null;
      _apiUid = null;
    }
    _uid = uid;
    if (uid == null) {
      _put(SessionPhase.signedOut);
      return;
    }
    await _load(uid, gen);
  }

  RentalApi _apiForUid(String uid) {
    if (_apiUid != uid) {
      _api = apiFor(uid);
      _apiUid = uid;
    }
    return _api!;
  }

  Future<void> _load(String uid, int gen) async {
    _put(SessionPhase.loadingProfile);
    try {
      final account = await _apiForUid(uid).me();
      if (_stale(gen)) return;
      if (account.uid != uid) {
        _put(SessionPhase.failed, errorCode: 'unauthorized');
        return;
      }
      if (account.roles.isEmpty) {
        _put(SessionPhase.chooseWorkspace, account: account);
        return;
      }
      Workspace? saved;
      try {
        saved = await preferences.last(uid);
      } catch (_) {
        /* Validate against the profile below. */
      }
      if (_stale(gen)) return;
      final workspace = account.roles.contains(saved)
          ? saved!
          : (account.roles.contains(Workspace.renter)
                ? Workspace.renter
                : account.roles.first);
      _put(SessionPhase.ready, account: account, workspace: workspace);
    } on ApiFailure catch (e) {
      if (_stale(gen)) return;
      _put(SessionPhase.failed, errorCode: e.code);
    } catch (_) {
      if (_stale(gen)) return;
      _put(SessionPhase.failed, errorCode: 'unavailable');
    }
  }

  Future<void> signIn() async {
    if (state.phase == SessionPhase.loadingProfile) return;
    _put(SessionPhase.loadingProfile);
    try {
      await identity.signIn();
    } catch (_) {
      if (_uid == null) {
        _put(SessionPhase.signedOut, errorCode: 'sign_in_failed');
      }
      return;
    }
    // Cancelled: no UID arrived, so return to a working button.
    if (_uid == null && !isClosed) _put(SessionPhase.signedOut);
  }

  Future<void> refreshProfile() async {
    final uid = _uid;
    if (uid == null) return;
    await _load(uid, ++_generation);
  }

  Future<void> enable(Workspace role) async {
    final uid = _uid;
    if (uid == null || state.phase == SessionPhase.loadingProfile) return;
    final gen = ++_generation;
    _put(SessionPhase.loadingProfile);
    try {
      final account = await _apiForUid(uid).addRole(role);
      if (_stale(gen)) return;
      if (account.uid != uid) {
        _put(SessionPhase.failed, errorCode: "unauthorized");
        return;
      }
      if (!account.roles.contains(role)) {
        _put(SessionPhase.failed, errorCode: 'forbidden');
        return;
      }
      try {
        await preferences.remember(uid, role);
      } catch (_) {
        /* The current session can continue. */
      }
      if (_stale(gen)) return;
      _put(SessionPhase.ready, account: account, workspace: role);
    } on ApiFailure catch (e) {
      if (_stale(gen)) return;
      _put(SessionPhase.failed, account: state.account, errorCode: e.code);
    } catch (_) {
      if (_stale(gen)) return;
      _put(
        SessionPhase.failed,
        account: state.account,
        errorCode: 'unavailable',
      );
    }
  }

  Future<void> switchTo(Workspace role) async {
    final uid = _uid;
    final account = state.account;
    if (uid == null || account == null || !account.roles.contains(role)) return;
    final gen = ++_generation;
    try {
      await preferences.remember(uid, role);
    } catch (_) {
      /* The current session can continue. */
    }
    if (_stale(gen)) return;
    _put(SessionPhase.ready, account: account, workspace: role);
  }

  Future<void> setLanguage(String code) async {
    if (!{'system', 'en', 'ar'}.contains(code)) return;
    try {
      await preferences.setLanguage(code);
    } catch (_) {
      /* Apply in memory. */
    }
    if (isClosed) return;
    emit(
      SessionState(
        phase: state.phase,
        account: state.account,
        workspace: state.workspace,
        language: code,
        errorCode: state.errorCode,
      ),
    );
  }

  Future<void> signOut() async {
    final uid = _uid;
    _generation++;
    _uid = null;
    _api = null;
    _apiUid = null;
    _put(SessionPhase.signedOut);
    try {
      await identity.signOut();
    } catch (_) {
      if (_uid == null) {
        _put(SessionPhase.signedOut, errorCode: 'sign_out_failed');
      }
    } finally {
      if (uid != null) {
        try {
          await preferences.clear(uid);
        } catch (_) {
          /* the next session validates its roles */
        }
      }
    }
  }

  @override
  Future<void> close() async {
    _generation++;
    await _sub?.cancel();
    return super.close();
  }
}
