import 'dart:async';

import 'package:popup/core/connected/rental_api.dart';
import 'package:popup/core/services/pilot_messaging_service.dart';
import 'package:popup/features/account/account_preferences.dart';
import 'package:popup/features/account/identity.dart';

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

class FakeMessaging implements PilotMessagingService {
  final fg = StreamController<PilotNotice>();
  final op = StreamController<PilotNotice>();
  PilotNotice? initial;
  bool grant = true;
  int permissionCalls = 0;

  @override
  Future<bool> requestPermission() async {
    permissionCalls++;
    return grant;
  }

  @override
  Future<String?> tokenForDeviceTest() async => null;
  @override
  Stream<PilotNotice> get foreground => fg.stream;
  @override
  Stream<PilotNotice> get opened => op.stream;
  @override
  Future<PilotNotice?> initialNotice() async => initial;
}
