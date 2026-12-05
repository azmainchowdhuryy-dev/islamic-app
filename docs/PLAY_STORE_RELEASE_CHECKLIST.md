# Noor Play Store Release Checklist

**App:** Noor: Prayer Times & Dua  
**Application ID:** `com.azmain.islamic_app`  
**Prepared version:** `1.0.7+8`  
**Target API:** 36

## Work prepared in the repository

- [x] Persistent Android upload key is used by GitHub Actions and Codemagic.
- [x] CI checks the keystore checksum, alias, SHA-1 and SHA-256.
- [x] Android compile SDK and target SDK are set to API 36.
- [x] GitHub Actions builds signed APKs and a signed Android App Bundle.
- [x] CI checks APK package ID, Target API and signing certificate.
- [x] CI checks the AAB signature and upload certificate.
- [x] Google Sign-In is optional. The main features do not require an account.
- [x] In-app account deletion requires Google reauthentication.
- [x] External account deletion instructions are published in the repository.
- [x] Privacy Policy is linked from the app's More screen.
- [x] Play Store Data Safety preparation notes are in `docs/PLAY_STORE_DATA_SAFETY.md`.
- [x] Current Play Store text is drafted in `docs/PLAY_STORE_LISTING_DRAFT.md`.

## Play Console tasks

These require the app owner's Play Console account and cannot be completed from the repository.

1. Create and verify the Google Play developer account.
2. Create the app entry with the exact application ID `com.azmain.islamic_app`.
3. Enroll in Play App Signing. Keep the current Noor upload key unchanged and store the Play App Signing certificate separately.
4. Upload the latest CI-generated AAB. Do not upload an older artifact from a previous CI run.
5. After Play App Signing is enabled, copy the Play App Signing certificate SHA-1 and SHA-256 from Play Console into Firebase Project Settings. Keep the upload certificate fingerprints there as well.
6. Verify Google Sign-In from an installation delivered by a Play testing track, not only a locally installed APK.
7. Add the final app icon, phone screenshots and feature graphic. Use real screenshots from the final build.
8. Complete the store listing, app category, contact details, content rating and target-audience declarations.
9. Add the Privacy Policy URL and the external Account Deletion URL to the relevant Play Console fields.
10. Complete the Data Safety form using the current Firebase SDK disclosures and the actual final AAB. The notes in this repository are a preparation aid, not a substitute for checking every Play Console question.
11. Declare the app's advertising status accurately. The current code does not include an advertising SDK or display ads.
12. Start Internal Testing, then Closed Testing if the developer account requires it.
13. Review tester feedback and crash reports before requesting Production access.

## Testing requirement for new Personal accounts

Personal developer accounts created after 13 November 2023 must complete a Closed Test with at least 12 testers opted in continuously for at least 14 days before applying for Production access. Confirm the account type and creation date in Play Console.

Official guidance: [Testing requirements for new personal developer accounts](https://support.google.com/googleplay/android-developer/answer/14151465).

## Payments and donations

The current app's Donate screen only displays mobile-wallet details and does not unlock digital features. Keep any contribution entirely voluntary and do not grant digital content, premium features, ad removal, backup or other in-app benefits in return for a direct mobile-wallet payment. Google Play treats direct tips/contributions differently from sales of digital goods. If Noor later sells a Pro tier, cloud backup, ad-free access or other digital functionality, review the current Payments policy and use Google Play Billing unless a stated exception applies.

Official guidance: [Google Play Payments policy](https://support.google.com/googleplay/android-developer/answer/10281818).

## Important limitations to disclose

- Google Sign-In is account authentication only. Cloud backup, cross-device sync and restore are not implemented.
- Local bookmarks, prayer logs, Tasbih counts, Quran activity, settings and audio are stored on the device.
- Google Login and account deletion still require a real-device test with a real Google account.
- Production release cannot be marked ready until the latest AAB has been uploaded to a testing track and verified from Play Store delivery.
