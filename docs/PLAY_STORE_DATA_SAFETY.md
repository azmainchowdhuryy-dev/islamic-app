# Noori Play Console Data Safety review

- Application ID: `com.azmain.islamic_app`
- Source baseline reviewed: `1.0.20+21` (`main` at `edb1b8e`); review changes are not a submitted artifact.
- Play Console comparison: 14 December 2026, **Data safety → Store listing preview**. Read only; no changes saved or submitted.
- Scope: confirm against the **exact signed AAB** and saved answers before the next submission. This is a reconciliation checklist, not a declaration of compliance.

## Saved answers versus the reviewed implementation

| Saved answer / category | Evidence and next check |
| --- | --- |
| Collects data: Yes. Account creation: OAuth. | Main uses optional Google Sign-In with Firebase Authentication; no password or phone OTP account creation. |
| Personal info collected: Name, Email address, User IDs. | Account displays Google name and email from Firebase; Firebase issues a user ID. Review optionality and account-management purpose against the exact AAB. |
| Diagnostics collected. | The direct dependencies do not include Crashlytics or a dedicated analytics SDK. Firebase Auth sends platform, SDK and security metadata: reconcile Diagnostics against the resolved Android libraries and their actual data, not merely whether there is a crash-report SDK. |
| App interactions collected and shared. | Online readers send requested surah/ayah/section IDs to their content providers. Verify actual payloads, provider retention and on whose behalf each provider processes the requests. Keep local bookmarks, Quran progress, prayer logs and Tasbih out of this category unless an actual transfer is observed. Do not assume the third parties qualify for the service-provider exemption or that their processing is ephemeral. |
| No Photos or Device or other IDs shown in preview. | When signed in, Account has access to the Google profile photo URL and fetches the image from Google's image host. Firebase Auth also sends IP and the Firebase Android App ID and user-agent metadata; these are not all automatically user/device IDs. Check whether the exact payloads and SDK behavior meet Play's Photos / Device or other IDs definitions. Do not mark or unmark these solely from this preview. |
| Encrypted in transit: Yes. | Auth and expected Quran text/audio endpoints use HTTPS. Verify effective release network configuration/redirects, including Google profile-photo requests. |
| External account deletion URL supplied. Data-only deletion: No. | In-app path: More → Account → Delete Noori account. The linked page directs users to request removal outside the app. Confirm both flows on a disposable test account. Local reading history, bookmarks, Tasbih, tracker and downloaded audio are not cloud-synced or removed by Firebase account deletion. Check both public policy/deletion URLs signed out. |

## Network and local data boundaries

- `quranenc.com`: Arabic verses, translations and footnotes; published `1.0.20+21` baseline may request Juz/page references from `api.quran.com` (this review candidate uses bundled Tanzil offsets instead); `verses.quran.foundation`: ayah audio streamed from a specific verse URL; `server8.mp3quran.net` (may redirect to `cdn.mp3quran.net`): full-surah audio downloads. Those services can receive the reference requested and ordinary connection metadata. No third-party retention guarantees have been verified.
- Manually selected city/area and calculation method plus profile preferences are stored locally. The Qibla compass requests foreground fine and coarse location. Coordinates are processed locally without persistence or transmission. A user may export selected settings and app records as a JSON backup through Android’s document picker. Noori does not upload backup data to its own server. Review the merged manifest of the exact artifact.
- Google login does not back up Noori data. Android Share hands content the user selected to the destination the user chose. No live-device counter has been added in this review; review that separately for Version 2.

## Release verification still needed

1. Check the resolved Flutter lockfile and Android dependency tree/merged manifest for the signed AAB, not only the constraints in `pubspec.yaml`.
2. Record actual categories, collection/share purposes, optionality and retention with evidence from the exact release. Check the interpretation of Diagnostics, App interactions, Google profile photo and Firebase technical data before making any change to the live answers.
3. Verify delete-account URLs and end-to-end deletion, plus offline/device-only behavior. Submit no revised declaration until the reviewed answers and release match.

Official references: [Firebase for Android data disclosures](https://firebase.google.com/docs/android/play-data-disclosure), [Google Play Data Safety](https://support.google.com/googleplay/android-developer/answer/10787469), [account deletion requirements](https://support.google.com/googleplay/android-developer/answer/13327111).
