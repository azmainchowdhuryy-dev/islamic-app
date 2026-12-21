import 'package:firebase_core/firebase_core.dart';

/// Firebase bootstrap for Noor.
///
/// Firebase remains optional until the Android Firebase configuration file
/// is added. A configuration error must not stop the local-first app.
class NoorFirebase {
  NoorFirebase._();

  static bool _initialized = false;
  static Future<bool>? _initializing;

  static bool get isInitialized => _initialized;

  static Future<bool> initialize() {
    if (_initialized) return Future.value(true);
    return _initializing ??= _start().whenComplete(() => _initializing = null);
  }

  static Future<bool> _start() async {
    try {
      if (Firebase.apps.isNotEmpty) {
        _initialized = true;
        return true;
      }
      await Firebase.initializeApp();
      _initialized = Firebase.apps.isNotEmpty;
      return _initialized;
    } on FirebaseException {
      _initialized = false;
      return false;
    } catch (_) {
      _initialized = false;
      return false;
    }
  }
}
