# Noor Play Console Data Safety Preparation Notes

**Application ID:** `com.azmain.islamic_app`  
**App version currently prepared:** `1.0.7+8`  
**Last reviewed:** 5 December 2026

These notes are a preparation aid for the Play Console Data Safety form. The Play Console answers must match the exact AAB submitted and the SDK disclosure guidance. Review this file again whenever Firebase or other dependencies change.

## Current implementation

- Google Sign-In is optional and uses Firebase Authentication.
- Noor reads the Google display name, email address and profile photo for the Account screen.
- Firebase Authentication generates a Firebase user ID and manages the account sign-in session.
- Firebase Authentication automatically processes IP address, authentication user-agent information and Firebase Android App ID. Its user-agent information includes the authentication SDK version and device platform. The Firebase user agent may also include device metadata and Firebase SDK versions.
- The app does not include Firebase Analytics, Crashlytics, AdMob, Firestore, Firebase Storage or Firebase Cloud Messaging in the current dependency list.
- Noor does not request GPS permission. The user selects a district manually and its reference coordinates are saved locally.
- Bookmarks, Tasbih counts, prayer logs, Quran reading activity, settings, cached Quran data and downloaded audio are stored on the device.
- Quran content and translations are requested from `quranenc.com`; Juz/page verse references are requested from `api.quran.com`.
- Individual-ayah audio is streamed from `verses.quran.foundation`. Complete Surah audio is downloaded only when requested, from `server8.mp3quran.net`.
- Google profile pictures are loaded from the photo URL returned by Google when the signed-in account has a profile photo.
- When users choose Share, Android passes the selected content to the destination app they choose.

## Data types to review in the Play Console form

The following are likely relevant and must be checked against the current Play Console form labels:

| Data | Why it is handled | When |
|---|---|---|
| Name | Google profile display name shown on the account screen | Optional Google sign-in |
| Email address | Google account identity and sign-in | Optional Google sign-in |
| User IDs | Firebase Authentication user identifier | Optional Google sign-in |
| IP address | Firebase Authentication security and abuse prevention | Authentication requests |
| Device/app technical information | Firebase authentication user-agent and Firebase Android App ID | Authentication requests |
| User-selected Quran/audio content | Sent only when the user explicitly chooses Android Share | User-initiated sharing |
| Network request information | QuranEnc receives text/translation requests; Quran.com receives Juz/page lookups; the audio hosts receive streaming or download requests | Quran reader and user-initiated audio |
| Profile image request | Google's image host receives a request for the Google profile photo | Signed-in user with a profile photo |

Do not mark the user's selected district as device location collection. Noor uses a manually selected district and does not request device GPS permission. Do not mark local-only bookmarks, Tasbih or prayer logs as transmitted to Noor's server.

## Items to confirm before submission

1. Review the current Firebase Authentication disclosure for the exact versions resolved in `pubspec.lock`.
2. Check whether Google Play classifies the Firebase IP address and technical identifiers under the current "Device or other IDs" and related data categories.
3. Answer collection and sharing questions based on the current Play Console definitions. Treat Google's Firebase SDK as a service provider and follow Google's current SDK guidance, rather than guessing at the sharing answer.
4. Confirm the form's encryption-in-transit and deletion answers. Firebase Authentication uses HTTPS. Audio downloads use HTTPS. The account deletion path is available in app and through the public deletion request page.
5. Confirm that the Privacy Policy and external deletion page are live and use their final public URLs.
6. Re-check the Data Safety form whenever a dependency or feature changes.

## Official references

- [Firebase for Android: Google Play data disclosure](https://firebase.google.com/docs/android/play-data-disclosure)
- [Firebase privacy and security](https://firebase.google.com/support/privacy)
- [Google Play: Data Safety requirements](https://support.google.com/googleplay/android-developer/answer/10787469)
- [Google Play: User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311)
