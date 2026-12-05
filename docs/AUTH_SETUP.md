# Noor Google and Phone Authentication Setup

## App behavior

- Signing in is optional. Noor's prayer times, Quran, Hadith, Dua, Tasbih, bookmarks and local preferences remain available without an account.
- Users can sign in with Google or a mobile number verified by SMS OTP.
- A signed-in user can link the other provider to the same Firebase account from More > Login / Account.
- Signing out does not delete locally stored data.
- This release adds Firebase Authentication only. It does not upload bookmarks, prayer logs, Tasbih counts or other personal data to Firestore.

## Android Firebase project

Use the Firebase project intended for Noor:

- Project ID: `noor-prayer-times-dua`
- Android application ID: `com.azmain.islamic_app`

In Firebase Console:

1. Open Project settings and select the Android app with application ID `com.azmain.islamic_app`.
2. Add the release certificate SHA-1 and SHA-256 fingerprints. The Codemagic workflow prints them in the step named `Print SHA fingerprints for Firebase setup`.
3. Under Authentication > Sign-in method, enable Google and Phone.
4. In Authentication settings, set the SMS region policy to allow Bangladesh (BD), and any other country the app is intended to serve.
5. For Google sign-in, ensure the Android app has a Web OAuth client. The downloaded config must include a web OAuth client entry (`client_type: 3`).
6. Download a fresh `google-services.json` after enabling Google sign-in.

Add the downloaded file to the repository at:

```
android/app/google-services.json
```

The Google Services Gradle plugin is declared in `android/settings.gradle.kts` and is applied by the app module only when this file exists. Without it, Noor still builds and runs offline, while the account screen shows that Firebase setup is pending.

## Phone SMS billing and consent

Firebase requires the project to be linked to a Cloud Billing account to enable and use phone-auth SMS. SMS delivery is subject to Firebase quotas and regional delivery quality. Review current pricing and usage limits in Google Cloud before enabling live OTP.

The app asks the user to consent before requesting an SMS and tells them that carrier charges may apply. Firebase/Google processes phone numbers for verification and abuse prevention. Phone verification SMS is billed per message and requires the Firebase project to be on the Blaze pay-as-you-go plan. Check the current regional SMS price in Firebase pricing before enabling production OTP.

## Build and test

After adding `google-services.json`:

1. Run the Android Signed Release APK and AAB Codemagic workflow on `main`.
2. Confirm the `Check signing secrets and decode keystore`, `Verify keystore password and alias`, and package/test/analyze steps pass.
3. Install the signed APK on a physical Android device.
4. Test Google sign-in and Bangladesh phone OTP with a real account and device.
5. Test linking the second provider while signed in, then sign out and sign back in using each linked method.

Do not publish until both providers have been tested on a real Android device. Never commit keystore files, passwords, service-account private keys or other signing secrets.
