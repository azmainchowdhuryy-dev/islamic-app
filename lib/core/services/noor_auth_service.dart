import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_service.dart';

/// Google Authentication entry point for Noori.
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
      throw StateError(
        'Firebase is not configured for this Noori installation.',
      );
    }
    return FirebaseAuth.instance;
  }

  User? get currentUser =>
      isAvailable ? FirebaseAuth.instance.currentUser : null;

  Stream<User?> get authStateChanges async* {
    if (await NoorFirebase.initialize()) {
      yield* FirebaseAuth.instance.authStateChanges();
    } else {
      yield null;
    }
  }

  bool get isSignedIn => currentUser != null;

  bool get hasGoogleProvider =>
      currentUser?.providerData.any(
        (info) => info.providerId == 'google.com',
      ) ??
      false;

  Future<void> _initializeGoogleSignIn() {
    return _googleInitialization ??= GoogleSignIn.instance
        .initialize()
        .catchError((Object e) {
          _googleInitialization = null;
          throw e;
        });
  }

  /// Signs in with Google.
  Future<UserCredential> signInWithGoogle() async {
    await NoorFirebase.initialize();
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

  /// Deletes the signed-in Noori Firebase Authentication account.
  ///
  /// Google reauthentication is required before deletion. Local Noori data is
  /// intentionally kept on the device because it is not stored in Firebase.
  Future<void> deleteAccount() async {
    final auth = _auth;
    final user = auth.currentUser;
    if (user == null) {
      throw StateError('There is no signed-in Noori account to delete.');
    }

    final hasGoogleProvider = user.providerData.any(
      (info) => info.providerId == 'google.com',
    );
    if (!hasGoogleProvider) {
      throw FirebaseAuthException(
        code: 'unsupported-provider',
        message: 'The current Noori account is not linked to Google.',
      );
    }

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
    await user.reauthenticateWithCredential(credential);
    await user.delete();

    // The Firebase user is already deleted. Revoke the Google grant when
    // supported, without turning a successful deletion into a failed result.
    try {
      await GoogleSignIn.instance.disconnect();
    } catch (_) {
      try {
        await GoogleSignIn.instance.signOut();
      } catch (_) {
        // The deleted Firebase account must remain deleted even if Google
        // session cleanup is unavailable on this device.
      }
    }
  }

  Future<void> signOut() async {
    if (!isAvailable) return;
    await _auth.signOut();
    if (_googleInitialization != null) {
      await GoogleSignIn.instance.signOut();
    }
  }
}
