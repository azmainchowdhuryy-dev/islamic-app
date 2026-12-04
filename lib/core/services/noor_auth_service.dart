import 'package:firebase_auth/firebase_auth.dart';

import 'firebase_service.dart';

/// Optional authentication access point.
///
/// No screen is forced to sign in. Until Firebase is configured, this service
/// safely reports a signed-out state and keeps the rest of Noor independent.
class NoorAuthService {
  NoorAuthService._();

  static final NoorAuthService instance = NoorAuthService._();

  FirebaseAuth? get _auth =>
      NoorFirebase.isInitialized ? FirebaseAuth.instance : null;

  User? get currentUser => _auth?.currentUser;

  Stream<User?> get authStateChanges =>
      _auth?.authStateChanges() ?? Stream<User?>.value(null);

  bool get isSignedIn => currentUser != null;

  Future<void> signOut() async {
    final auth = _auth;
    if (auth == null) return;
    await auth.signOut();
  }
}
