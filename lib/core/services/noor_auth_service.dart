import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'firebase_service.dart';

/// Firebase Authentication entry point for Noor.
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

  bool get hasPhoneProvider =>
      (currentUser?.phoneNumber?.isNotEmpty ?? false) ||
      (currentUser?.providerData.any((info) => info.providerId == 'phone') ??
          false);

  Future<void> _initializeGoogleSignIn() {
    return _googleInitialization ??= GoogleSignIn.instance.initialize();
  }

  /// Signs in with Google, or links Google to the currently signed-in user.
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

  /// Starts Firebase's native Android phone verification flow.
  Future<void> sendPhoneCode({
    required String phoneNumber,
    required void Function(String verificationId, int? resendToken) onCodeSent,
    required void Function(FirebaseAuthException error) onVerificationFailed,
    required Future<void> Function(UserCredential result)
        onVerificationCompleted,
    required void Function(String verificationId) onCodeAutoRetrievalTimeout,
    int? forceResendingToken,
  }) async {
    final auth = _auth;
    await auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      timeout: const Duration(seconds: 60),
      forceResendingToken: forceResendingToken,
      verificationCompleted: (credential) async {
        try {
          final result = await _signInOrLinkPhoneCredential(auth, credential);
          await onVerificationCompleted(result);
        } on FirebaseAuthException catch (error) {
          onVerificationFailed(error);
        }
      },
      verificationFailed: onVerificationFailed,
      codeSent: onCodeSent,
      codeAutoRetrievalTimeout: onCodeAutoRetrievalTimeout,
    );
  }

  /// Verifies the OTP and signs in, or links the phone to the current account.
  Future<UserCredential> confirmPhoneCode({
    required String verificationId,
    required String smsCode,
  }) async {
    final credential = PhoneAuthProvider.credential(
      verificationId: verificationId,
      smsCode: smsCode,
    );
    return _signInOrLinkPhoneCredential(_auth, credential);
  }

  Future<UserCredential> _signInOrLinkPhoneCredential(
    FirebaseAuth auth,
    PhoneAuthCredential credential,
  ) {
    final current = auth.currentUser;
    if (current != null) {
      if (current.phoneNumber?.isNotEmpty == true ||
          current.providerData.any((info) => info.providerId == 'phone')) {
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

/// Converts common Bangladeshi mobile formats to Firebase E.164 format.
/// International numbers must include their country code.
String normalizeNoorPhoneNumber(String input) {
  final compact = input.trim().replaceAll(RegExp(r'[\s()\-]'), '');
  if (compact.isEmpty) {
    throw const FormatException('Phone number is required.');
  }

  if (RegExp(r'^\+?[1-9]\d{7,14}$').hasMatch(compact)) {
    return compact.startsWith('+') ? compact : '+$compact';
  }

  final digits = compact.replaceAll(RegExp(r'\D'), '');
  if (RegExp(r'^01[3-9]\d{8}$').hasMatch(digits)) {
    return '+88$digits';
  }
  if (RegExp(r'^8801[3-9]\d{8}$').hasMatch(digits)) {
    return '+$digits';
  }

  throw const FormatException(
    'Enter a valid mobile number with country code, for example 01XXXXXXXXX.',
  );
}
