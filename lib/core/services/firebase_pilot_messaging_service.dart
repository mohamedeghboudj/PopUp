import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../config/demo_config.dart';
import 'pilot_messaging_service.dart';

class FirebasePilotMessagingService implements PilotMessagingService {
  FirebasePilotMessagingService._(this._messaging);

  final FirebaseMessaging _messaging;
  bool _optedIn = false;

  /// Null when the flag is off or Firebase fails, so the app still works.
  static Future<FirebasePilotMessagingService?> create() async {
    if (!pushEnabled) return null;
    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      return FirebasePilotMessagingService._(FirebaseMessaging.instance);
    } catch (_) {
      debugPrint('Push disabled: Firebase initialization failed.');
      return null;
    }
  }

  static PilotNotice? _toNotice(RemoteMessage m) {
    final id = m.messageId;
    if (id == null || id.isEmpty) return null;
    if (m.data['screen'] != 'requests') return null;
    return PilotNotice(id: id, screen: 'requests');
  }

  static Iterable<PilotNotice> _expand(RemoteMessage m) {
    final n = _toNotice(m);
    return n == null ? const [] : [n];
  }

  @override
  Stream<PilotNotice> get foreground =>
      FirebaseMessaging.onMessage.expand(_expand);

  @override
  Stream<PilotNotice> get opened =>
      FirebaseMessaging.onMessageOpenedApp.expand(_expand);

  @override
  Future<PilotNotice?> initialNotice() async {
    try {
      final m = await _messaging.getInitialMessage();
      return m == null ? null : _toNotice(m);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> requestPermission() async {
    try {
      final s = await _messaging.requestPermission();
      final granted =
          s.authorizationStatus == AuthorizationStatus.authorized ||
          s.authorizationStatus == AuthorizationStatus.provisional;
      if (granted) {
        await _messaging.register().timeout(const Duration(seconds: 20));
        await _messaging.setAutoInitEnabled(true);
        _optedIn = true;
      }
      return granted;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<String?> tokenForDeviceTest() async {
    if (!kDebugMode || !_optedIn) return null;
    final registered = Completer<String>();
    final subscription = _messaging.onRegistered.listen((id) {
      if (!registered.isCompleted) registered.complete(id);
    });
    try {
      await _messaging.register().timeout(const Duration(seconds: 20));
      return await registered.future.timeout(const Duration(seconds: 15));
    } catch (_) {
      return null;
    } finally {
      await subscription.cancel();
    }
  }
}
