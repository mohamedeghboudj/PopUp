import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

abstract interface class Identity {
  /// Emits the Firebase UID, or null when signed out.
  Stream<String?> get changes;

  /// Returns normally if the user cancels. A real failure throws.
  Future<void> signIn();

  /// Fresh ID token, or null if the active UID is no longer [uid].
  Future<String?> tokenFor(String uid);
  Future<void> signOut();
}

class GoogleIdentity implements Identity {
  static Future<void>? _initialised;

  static Future<void> _init() =>
      _initialised ??= GoogleSignIn.instance.initialize();

  @override
  Stream<String?> get changes =>
      FirebaseAuth.instance.authStateChanges().map((user) => user?.uid);

  @override
  Future<void> signIn() async {
    try {
      await _init();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null) throw StateError('no_google_token');
      await FirebaseAuth.instance.signInWithCredential(
        GoogleAuthProvider.credential(idToken: idToken),
      );
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      rethrow;
    }
  }

  @override
  Future<String?> tokenFor(String uid) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || user.uid != uid) return null;
    final token = await user.getIdToken();
    if (FirebaseAuth.instance.currentUser?.uid != uid) return null;
    return token;
  }

  @override
  Future<void> signOut() async {
    try {
      await _init();
      await GoogleSignIn.instance.signOut();
    } finally {
      await FirebaseAuth.instance.signOut();
    }
  }
}
