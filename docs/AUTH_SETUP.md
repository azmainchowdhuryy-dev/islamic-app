# Noor Google Authentication Setup

## Current app behavior

- Signing in is optional. Prayer times, Quran, Hadith, Dua, Tasbih, bookmarks and local preferences remain available without an account.
- This app release supports **Google Sign-In only**. It does not implement phone-number sign-in or SMS OTP.
- Signing out does not delete locally stored Noor data.
- Firebase Authentication stores the Noor account identity. This release does not upload bookmarks, prayer logs, Tasbih counts, Quran activity or settings to Firestore or another Noor cloud database.
- Google Sign-In is not a backup service. Cloud backup and restore are not implemented.

## Firebase project and Android app

- Firebase project ID: `noor-prayer-times-dua`
- Android application ID: `com.azmain.islamic_app`

In Firebase Console:

1. Open Project settings and select the Android app whose package name is `com.azmain.islamic_app`.
2. Under Authentication > Sign-in method, enable **Google**. Phone authentication is not used by the current app.
3. Make sure the Google provider has a Web OAuth client. The downloaded `google-services.json` must contain a Web OAuth client entry (`client_type: 3`).
4. Add the Noor upload certificate SHA-1 and SHA-256 fingerprints shown below to the Android app in Firebase Project settings.
5. Download a fresh `google-services.json` after changing Firebase app or OAuth configuration.

The persistent Noor upload certificate verified by GitHub Actions is:

- SHA-1: `BC:39:E8:89:0B:1F:D6:34:7B:CB:B3:C2:AF:18:EC:76:2C:6A:A5:A0`
- SHA-256: `8E:CD:EB:F6:2C:10:30:E7:4D:BD:B6:57:53:6F:0F:AE:9B:5B:42:19:6E:5F:22:3C:F4:C8:1C:E6:2C:43:4A:9E`

Add the downloaded file at:

```
android/app/google-services.json
```

The Google Services Gradle plugin is declared in `android/settings.gradle.kts` and applied by the app module when this file exists. The app must remain usable if Firebase initialization fails.

## Signing configuration

Never generate or replace the Noor upload keystore after the Play Console app has been created. The same key must be used for future uploads.

Codemagic variable group `noor_keystore_generation`:

- `NOOR_KEYSTORE_BASE64`
- `NOOR_KEYSTORE_PASSWORD`
- `NOOR_KEY_PASSWORD`

GitHub Actions secrets:

- `NOOR_RELEASE_KEYSTORE_BASE64`
- `NOOR_KEYSTORE_PASSWORD`
- `NOOR_KEY_PASSWORD`

Do not print, commit or share the secrets or the keystore file. CI checks the keystore checksum, alias and certificate SHA fingerprints before building.

## Release verification

1. Run the Android Signed Release APK and AAB workflow.
2. Confirm static analysis, tests, APK build, AAB build and signature verification pass.
3. Install the signed APK on a physical Android device.
4. Test Google sign-in, sign-out, reauthentication and account deletion with a real Google account.
5. After enabling Play App Signing, add the Play App Signing certificate SHA-1 and SHA-256 to Firebase as well. The Play App Signing certificate is distinct from the upload certificate.
6. Keep the app's public Privacy Policy and Account Deletion pages available and link them in Play Console.

## Known limitations

- Firebase Authentication only manages account identity.
- No cloud backup, cross-device sync or restore is implemented.
- Bookmarks, prayer logs, Tasbih counts, Quran reading activity, preferences and downloaded audio remain local to the device.
- Do not describe local records as backed up or synchronized until a separate cloud data implementation has been built and tested.

Never commit keystore files, passwords, service-account private keys or other signing secrets.
