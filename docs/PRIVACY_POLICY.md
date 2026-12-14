# Privacy Policy for Noor: Prayer Times & Dua

**Effective date: 5 December 2026**

Noor: Prayer Times & Dua ("Noor", "the app", "we" or "our") is an Islamic prayer and learning app. This policy explains what information is handled by the app, why it is used, where it is stored and how you can request account deletion.

You can use Noor's main features without creating an account.

## 1. Information handled by Noor

### Google account information

If you choose to sign in, Noor uses Google Sign-In and Firebase Authentication. The app receives and displays the name, email address and profile photo made available by your Google account, together with a Firebase user identifier and sign-in status.

Google and Firebase process authentication information to verify the account and maintain the sign-in session. The Firebase Authentication SDK also automatically sends the user's IP address, authentication user-agent information (including authentication SDK version and device platform) and the Firebase Android App ID with authentication requests. Firebase's broader user-agent metadata can include operating system and device model details and the Firebase SDK versions used by the app. Google states that it uses these items to operate, maintain and secure Firebase Authentication. Noor does not ask for or store your Google password. You can use Noor without signing in.

Firebase documents that authentication IP logs are kept for a few weeks. Other Firebase Authentication information is retained until the project owner deletes the associated user, after which removal from live and backup systems can take up to 180 days. See [Firebase's Android data disclosure](https://firebase.google.com/docs/android/play-data-disclosure) and [Firebase privacy and security information](https://firebase.google.com/support/privacy).

### Information stored on your device

Noor stores app preferences and activity locally on your Android device. Depending on the features you use, this can include:

- Your selected Bangladesh district or city and prayer calculation preferences.
- Language, theme, font size and notification settings.
- Bookmarks for Quran, Hadith and Dua content.
- Tasbih counts, targets and selected dhikr.
- Prayer tracker entries and Quran reading activity.
- Quran text cache and audio files that you choose to download.
- Reminder choices and the dates used to schedule optional in-app prompts.

This information is kept in the app's local database, app preferences and private app storage. It is not uploaded to a Noor cloud account. Signing in does not back up or synchronize this information.

### Location

Noor does not request GPS or precise device-location permission. You select a district or city manually from the in-app list. Noor uses the selected area's reference coordinates to calculate prayer times and schedule local prayer notifications. The selected location is stored on your device.

### Notifications

If you grant notification permission and enable reminders, Noor schedules local notifications on your device for prayer times and morning/evening adhkar. These are local notifications, not push messages sent from a Noor server.

### Quran reference requests and audio downloads

When you browse or open Quran content, Noor connects to these third-party services as needed:

- `quranenc.com` provides the Arabic/Bengali Surah names and Quran text with Bengali or English translations and footnotes.
- Older Noor builds may request verse references from `api.quran.com` when opening a Juz or page. Builds with the bundled Juz/page index resolve those references on your device instead.
- `verses.quran.foundation` provides streamed ayah recitation audio when you play an individual ayah.
- `server8.mp3quran.net` (which may redirect to `cdn.mp3quran.net`) provides complete Surah recitation files when you choose to download audio for offline use.

These requests can include the Surah, verse, Juz or page reference needed to retrieve the content, along with ordinary connection information such as your IP address and request metadata. They do not send your bookmarks, Tasbih counts, prayer logs or Google account password. Downloaded Quran text and audio are cached locally on your device. The third parties' own privacy practices apply to their services.

If you are signed in and Noor displays your Google profile picture, the image is loaded from the photo URL provided by Google. This sends a normal image request to Google's image host.

### Sharing

When you use a Share action, Android opens the system share sheet and sends the content you selected to the app or service you choose. That destination handles the information under its own privacy policy. Noor does not receive a copy of the information you send through another app's share service.

## 2. How information is used

Noor uses the information described above only to:

- Provide optional Google account sign-in and account management.
- Display your Google profile information on the account screen.
- Save your preferences and activity on your device.
- Calculate prayer times for the district you selected.
- Schedule local notifications you have enabled.
- Download and play Quran recitation audio you request.
- Share content when you explicitly choose a destination app.

## 3. Service providers and sharing

Google Sign-In and Firebase Authentication are provided by Google. When you sign in, Google/Firebase process the information needed for authentication and account operation under their own terms and privacy documentation.

The Quran audio host receives the network request when you download audio. An app or service you select through Android's share sheet receives the content you choose to share.

We do not sell or rent personal information. Noor does not currently include advertising SDKs, third-party analytics SDKs or crash-reporting SDKs.

## 4. Cloud storage and backup

Noor currently has no Noor-operated cloud database, cloud backup, cross-device synchronization or restore feature. Firebase is used for authentication only. Your bookmarks, Tasbih counts, prayer tracker, reading activity, settings and downloaded audio remain on your device.

Do not uninstall the app or clear its storage if you need to keep local information that has not been exported.

## 5. Retention and deletion

Local app information remains on your device until you remove it by clearing Noor's app storage, uninstalling the app, or using a relevant in-app removal control.

If you have a Noor Google account, you can delete the Firebase Authentication account from **More > Login / Account > Delete Noor account**. Noor will ask Google to verify your identity again before deleting the Firebase account. Account deletion removes the Noor authentication record. It does not delete your Google account.

Local bookmarks, Tasbih counts, prayer logs, settings and downloaded audio are separate from the Firebase account and remain on the device after account deletion. To remove those local records as well, clear Noor's app storage or uninstall the app.

You can also request account deletion outside the app by following the instructions in the [Noor Account Deletion page](https://github.com/azmainchowdhuryy-dev/islamic-app/blob/main/docs/DELETE_ACCOUNT.md).

## 6. Security

Noor keeps local app data in Android app-specific storage and uses Google/Firebase for account authentication. No method of storage or transmission is completely risk-free. Protect your device with a screen lock and keep Android up to date.

## 7. Children's privacy

Noor is a general Islamic prayer and learning app. It is not designed to collect personal information from children. A parent or guardian who believes that a child has used Google Sign-In in Noor may contact us to request account deletion.

## 8. Changes to this policy

We may update this policy when app features or data practices change. The effective date at the top of this page will be updated when a revised policy is published.

## 9. Contact

For privacy questions or an external account-deletion request, contact:

- Email: [azmain93@gmail.com](mailto:azmain93@gmail.com)
- Phone: +880 1750-888880

Please do not send passwords, one-time verification codes or other sign-in credentials by email.
