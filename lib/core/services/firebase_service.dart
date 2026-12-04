import 'package:firebase_core/firebase_core.dart';

/// Firebase bootstrap for Noor.
///
/// Firebase stays optional until the Android google-services.json file is
/// added. A configuration error must not stop the local-first app from
/// opening or using its offline features.
class NoorFirebase {
  NoorFirebase._();

  static bool _initialized = false;
  static bool _initializationAttempted = false;

  static bool get isInitialized => _initialized;

  static Future<bool> initialize() async {
    if (_initialized) return true;
    if (_initializationAttempted) return false;
    _initializationAttempted = true;

    try {
      if (Firebase.apps.isNotEmpty) {
        _initialized = true;
        return true;
      }
      await Firebase.initializeApp();
      _initialized = Firebase.apps.isNotEmpty;
      return _initialized;
    } on FirebaseException {
      // Expected until platform Firebase configuration is supplied.
      _initialized = false;
      return false;
    } catch (_) {
      // Keep Noor usable offline if Firebase is unavailable.
      _initialized = false;
      return false;
    }
  }
}
