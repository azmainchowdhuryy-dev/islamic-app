import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_service.dart';

/// Google Authentication entry point for Noor.
///
/// Local prayer times, Quran, Tasbih, bookmarks and preferences remain usable
/// without signing in. Authentication only manages the user's account.
class NoorAuthService {
  NoorAuthService._();

  static final NoorAuthService instance = NoorAuthService._();

  static Future<void>? _googleInitialization;

  bool get isAvailable => NoorFirebase.isInitialized;

  FirebaseAuth get _auth {
    if (!isAvailable) {
      throw StateError('Firebase is not configured for this Noor installation.');
    }
    return FirebaseAuth.instance;
  }

  User? get currentUser => isAvailable ? FirebaseAuth.instance.currentUser : null;

  Stream<User?> get authStateChanges => isAvailable
      ? FirebaseAuth.instance.authStateChanges()
      : Stream<User?>.value(null);

  bool get isSignedIn => currentUser != null;

  bool get hasGoogleProvider =>
      currentUser?.providerData.any((info) => info.providerId == 'google.com') ??
      false;

  Future<void> _initializeGoogleSignIn() {
    return _googleInitialization ??= GoogleSignIn.instance.initialize();
  }

  /// Signs in with Google.
  Future<UserCredential> signInWithGoogle() async {
    final auth = _auth;
    await _initializeGoogleSignIn();

    final googleAccount = await GoogleSignIn.instance.authenticate();
    final idToken = googleAccount.authentication.idToken;
    if (idToken == null || idToken.isEmpty) {
      throw FirebaseAuthException(
        code: 'google-id-token-missing',
        message: 'Google did not return an ID token.',
      );
    }

    final credential = GoogleAuthProvider.credential(idToken: idToken);
    final current = auth.currentUser;
    if (current != null) {
      if (current.providerData.any((info) => info.providerId == 'google.com')) {
        throw FirebaseAuthException(code: 'provider-already-linked');
      }
      return current.linkWithCredential(credential);
    }
    return auth.signInWithCredential(credential);
  }

  Future<void> signOut() async {
    if (!isAvailable) return;
    await _auth.signOut();
    if (_googleInitialization != null) {
      await GoogleSignIn.instance.signOut();
    }
  }
}
