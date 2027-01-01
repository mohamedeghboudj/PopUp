import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:popup/core/connected/rental_api.dart';
import 'package:popup/features/account/account_preferences.dart';
import 'package:popup/features/account/identity.dart';
import 'package:popup/features/account/session_cubit.dart';

import '../../support/connected_fixture.dart';

class FakeIdentity implements Identity {
  final _c = StreamController<String?>.broadcast();
  String? current;
  int signInCalls = 0;
  int signOutCalls = 0;
  String? signInUid;

  void emit(String? uid) {
    current = uid;
    _c.add(uid);
  }

  @override
  Stream<String?> get changes async* {
    yield current; // like authStateChanges: initial state first
    yield* _c.stream;
  }

  @override
  Future<void> signIn() async {
    signInCalls++;
    if (signInUid != null) emit(signInUid);
  }

  @override
  Future<String?> tokenFor(String uid) async => 'token';
  @override
  Future<void> signOut() async {
    signOutCalls++;
    emit(null);
  }
}

class MemoryPrefs implements AccountPreferences {
  final data = <String, String>{};
  @override
  Future<String> language() async => data['lang'] ?? 'system';
  @override
  Future<void> setLanguage(String code) async => data['lang'] = code;
  @override
  Future<Workspace?> last(String uid) async {
    for (final w in Workspace.values) {
      if (w.name == data['ws.$uid']) return w;
    }
    return null;
  }

  @override
  Future<void> remember(String uid, Workspace w) async =>
      data['ws.$uid'] = w.name;
  @override
  Future<void> clear(String uid) async => data.remove('ws.$uid');
}

class GatedApi extends FixtureApi {
  GatedApi(super.account);
  final gate = Completer<void>();
  @override
  Future<Account> me() async {
    await gate.future;
    return super.me();
  }
}

void main() {
  late FakeIdentity identity;
  late MemoryPrefs prefs;
  late FixtureApi api;
  late SessionCubit cubit;

  Future<void> boot(Account account, {String? stored}) async {
    identity = FakeIdentity();
    prefs = MemoryPrefs();
    if (stored != null) prefs.data['ws.${account.uid}'] = stored;
    api = FixtureApi(account);
    cubit = SessionCubit(
      identity: identity,
      preferences: prefs,
      apiFor: (_) => api,
    );
    addTearDown(cubit.close);
    await cubit.start();
  }

  Future<void> signInAs(String uid) async {
    identity.emit(uid);
    await pumpEventQueue();
  }

  test('new user without roles must choose a workspace', () async {
    await boot(Account('u1', {}, {}));
    await signInAs('u1');
    expect(cubit.state.phase, SessionPhase.chooseWorkspace);
  });

  test('enable renter adds the role and becomes ready', () async {
    await boot(Account('u1', {}, {}));
    await signInAs('u1');
    await cubit.enable(Workspace.renter);
    expect(cubit.state.phase, SessionPhase.ready);
    expect(cubit.state.workspace, Workspace.renter);
    expect(await prefs.last('u1'), Workspace.renter);
  });

  test('switching keeps the UID and needs no Google prompt', () async {
    await boot(Account('u1', {Workspace.renter}, {}));
    await signInAs('u1');
    await cubit.enable(Workspace.host);
    expect(cubit.state.workspace, Workspace.host);
    await cubit.switchTo(Workspace.renter);
    expect(cubit.state.workspace, Workspace.renter);
    expect(cubit.state.account!.uid, 'u1');
    expect(identity.signInCalls, 0);
  });

  test('a stored host preference never grants Host', () async {
    await boot(Account('u1', {Workspace.renter}, {}), stored: 'host');
    await signInAs('u1');
    expect(cubit.state.workspace, Workspace.renter);
    await cubit.switchTo(Workspace.host);
    expect(cubit.state.workspace, Workspace.renter);
  });

  test('invalid stored value is ignored', () async {
    await boot(Account('u1', {Workspace.renter}, {}), stored: 'admin');
    await signInAs('u1');
    expect(cubit.state.phase, SessionPhase.ready);
    expect(cubit.state.workspace, Workspace.renter);
  });

  test('failed profile read can be retried', () async {
    await boot(Account('u1', {Workspace.renter}, {}));
    api.failure = const ApiFailure('unavailable');
    await signInAs('u1');
    expect(cubit.state.phase, SessionPhase.failed);
    expect(cubit.state.errorCode, 'unavailable');
    api.failure = null;
    await cubit.refreshProfile();
    expect(cubit.state.phase, SessionPhase.ready);
  });

  test('cancelled sign-in returns to a working button', () async {
    await boot(Account('u1', {}, {}));
    identity.emit(null);
    await pumpEventQueue();
    await cubit.signIn(); // fake cancels: signInUid is null
    expect(cubit.state.phase, SessionPhase.signedOut);
    expect(cubit.state.errorCode, isNull);
    expect(identity.signInCalls, 1);
  });

  test('sign-out clears the workspace and the account', () async {
    await boot(Account('u1', {Workspace.renter}, {}));
    await signInAs('u1');
    await cubit.switchTo(Workspace.renter);
    expect(await prefs.last('u1'), Workspace.renter);
    await cubit.signOut();
    await pumpEventQueue();
    expect(cubit.state.phase, SessionPhase.signedOut);
    expect(cubit.state.account, isNull);
    expect(await prefs.last('u1'), isNull);
    expect(identity.signOutCalls, 1);
  });

  test(
    'a late response for an old UID cannot restore the old session',
    () async {
      identity = FakeIdentity();
      prefs = MemoryPrefs();
      final old = GatedApi(Account('old', {Workspace.host}, {}));
      final fresh = FixtureApi(Account('new', {Workspace.renter}, {}));
      cubit = SessionCubit(
        identity: identity,
        preferences: prefs,
        apiFor: (uid) => uid == 'old' ? old : fresh,
      );
      addTearDown(cubit.close);
      await cubit.start();

      identity.emit('old');
      await pumpEventQueue();
      identity.emit('new');
      await pumpEventQueue();
      expect(cubit.state.account!.uid, 'new');

      old.gate.complete();
      await pumpEventQueue();
      expect(cubit.state.account!.uid, 'new');
      expect(cubit.state.workspace, Workspace.renter);
    },
  );

  test('language is validated and persisted', () async {
    await boot(Account('u1', {}, {}));
    await cubit.setLanguage('ar');
    expect(cubit.state.language, 'ar');
    await cubit.setLanguage('fr');
    expect(cubit.state.language, 'ar');
    expect(prefs.data['lang'], 'ar');
  });
}
