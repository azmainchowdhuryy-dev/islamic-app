# Noor Firebase Integration

This branch contains the first, offline-safe FlutterFire foundation.

## Implemented in this branch

- Added `firebase_core`, `firebase_auth`, and `cloud_firestore` Flutter packages.
- Added `NoorFirebase.initialize()` and called it during app startup.
- Firebase initialization failure is contained. Noor continues to open with its existing local-first features when Firebase configuration is not present.
- Added `NoorAuthService` as the single optional entry point for auth state and sign-out.
- No local database, bookmark, prayer log, Tasbih, or preferences data is migrated or overwritten.
- No sign-in screen or cloud sync is enabled yet.

## Firebase project values

- Firebase project ID: `noor-prayer-times-dua`
- Android application ID: `com.azmain.islamic_app`
- Firebase Android app must use the exact application ID above.

## Remaining Android configuration

Do not apply the Google Services Gradle plugin until the correct `google-services.json` is available. Firebase's Android setup requires the JSON file in `android/app/` and the Google Services Gradle plugin to process it.

1. Complete the release-keystore build and obtain the SHA-1 and SHA-256 fingerprints from its build log.
2. In Firebase Console, open Project settings, select the Android app, and add both fingerprints.
3. Download a fresh `google-services.json` for `com.azmain.islamic_app`.
4. Add that file at `android/app/google-services.json`. It contains project/app identifiers, not private signing passwords. Do not put keystore passwords or service-account private keys in it.
5. Add Google Services plugin version `4.6.0` to the root `android/settings.gradle.kts` plugins block with `apply false`.
6. Apply `id("com.google.gms.google-services")` in `android/app/build.gradle.kts`.
7. Run `flutter pub get`, tests, analyzer, and an Android release build in Codemagic.

The current `main.dart` deliberately catches Firebase initialization errors so a missing config does not block offline use. Once the JSON and Gradle plugin are in place, verify that `NoorFirebase.isInitialized` becomes true on an Android device.

## Authentication and cloud sync still pending

- Add the sign-in/account UI and phone OTP flow.
- Add Google sign-in after configuring the Android SHA fingerprints and OAuth consent/client settings.
- Implement Firestore repositories under `users/{uid}` only.
- Keep the current SQLite/SharedPreferences stores as the offline source of truth.
- Design and test per-record merge behavior before syncing existing local data.
- Replace the current deny-all Firestore rules only after reviewing every repository operation. Test rules in the Firebase Emulator or Rules Playground before production deployment.

## Safety

Authentication remains optional. Signing out must not delete cloud records. A user must never read or write another user's data. Do not deploy permissive catch-all Firestore rules.
