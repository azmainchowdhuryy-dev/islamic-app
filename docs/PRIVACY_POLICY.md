# Privacy Policy for Noori : Quran & Prayer Times

**Effective date: 23 December 2026**

Noori : Quran & Prayer Times (formerly Noor: Prayer Times & Dua; "Noori", "the app", "we" or "our") is an Islamic prayer and learning app. This policy explains what information is handled by the app, why it is used, where it is stored and how you can request account deletion.

You can use Noori's main features without creating an account.

## 1. Information handled by Noori

### Google account information

If you choose to sign in, Noori uses Google Sign-In and Firebase Authentication. The app receives and displays the name, email address and profile photo made available by your Google account, together with a Firebase user identifier and sign-in status.

Google and Firebase process authentication information to verify the account and maintain the sign-in session. The Firebase Authentication SDK also automatically sends the user's IP address, authentication user-agent information (including authentication SDK version and device platform) and the Firebase Android App ID with authentication requests. Firebase's broader user-agent metadata can include operating system and device model details and the Firebase SDK versions used by the app. Google states that it uses these items to operate, maintain and secure Firebase Authentication. Noori does not ask for or store your Google password. You can use Noori without signing in.

Firebase documents that authentication IP logs are kept for a few weeks. Other Firebase Authentication information is retained until the project owner deletes the associated user, after which removal from live and backup systems can take up to 180 days. See [Firebase's Android data disclosure](https://firebase.google.com/docs/android/play-data-disclosure) and [Firebase privacy and security information](https://firebase.google.com/support/privacy).

### Information stored on your device

Noori stores app preferences and activity locally on your Android device. Depending on the features you use, this can include:

- Your manually selected district or city and prayer calculation preferences.
- Language, theme, font size and notification settings.
- Bookmarks for Quran, Hadith and Dua content.
- Tasbih counts, targets and selected dhikr.
- Prayer tracker entries and Quran reading activity.
- Quran text cache and audio files that you choose to download.
- Reminder choices, personal duas, user-entered mosque and congregation schedules, reading goals, and the dates used to schedule optional prompts.
- Local app-health diagnostic counters used to show operational status on your device.

This information is kept in the app's local database, app preferences and private app storage. It is not uploaded to a Noori cloud account. Signing in does not back up or synchronize this information.

### Location

In version 1.0.25, Noori does not request device location permission. You select a district or city manually from the in-app list. Noori uses the selected area's reference coordinates to calculate prayer times and schedule local prayer notifications. The selected location is stored on your device.

### Notifications

If you grant notification permission and enable reminders, Noori schedules local notifications on your device for enabled prayer reminders, morning/evening adhkar, congregation reminders, personal dua reminders and Islamic calendar events, according to your settings. These are local notifications, not push messages sent from a Noori server.

### Quran reference requests and audio downloads

Quran reading data and a chapter, Juz and page index are bundled with Noori for offline reading. The app provides links to QuranEnc and other reference websites. When you open a source link, that website's privacy practices apply. When you request audio, Noori connects to these third-party services as needed:

- `verses.quran.foundation` provides streamed Alafasy ayah recitations.
- `everyayah.com` provides streamed Al-Husary ayah recitations.
- `server8.mp3quran.net` and `server13.mp3quran.net` provide complete Surah recitations for offline downloads and may redirect requests to their content delivery hosts.

These requests can include the Surah, verse, Juz or page reference needed to retrieve the content, along with ordinary connection information such as your IP address and request metadata. They do not send your bookmarks, Tasbih counts, prayer logs or Google account password. Downloaded Quran text and audio are cached locally on your device. The third parties' own privacy practices apply to their services.

If you are signed in and Noori displays your Google profile picture, the image is loaded from the photo URL provided by Google. This sends a normal image request to Google's image host.

### Sharing

When you use a Share action, including voluntary sharing of a mosque timetable, Android opens the system share sheet and sends the content you selected to the app or service you choose. That destination handles the information under its own privacy policy. Noori does not receive a copy of the information you send through another app's share service.

## 2. How information is used

Noori uses the information described above only to:

- Provide optional Google account sign-in and account management.
- Display your Google profile information on the account screen.
- Save your preferences and activity on your device.
- Calculate prayer times for the district you selected.
- Schedule local notifications you have enabled.
- Download and play Quran recitation audio you request.
- Share content when you explicitly choose a destination app.

## 3. Service providers and sharing

Google Sign-In and Firebase Authentication are provided by Google. When you sign in, Google/Firebase process the information needed for authentication and account operation under their own terms and privacy documentation.

The Quran audio hosts receive the network request when you download audio. An app or service you select through Android's share sheet receives the content you choose to share.

We do not sell or rent personal information. Noori does not currently include advertising SDKs, third-party analytics SDKs or crash-reporting SDKs.

## 4. Cloud storage and backup

Noori has no Noori-operated cloud database or automatic cross-device synchronization. You can create or restore an optional password-protected backup through Android’s document picker. The file contains selected preferences and personal records, such as bookmarks, Tasbih counters and prayer records. It does not include Google sign-in credentials or downloaded Quran audio. Noori does not upload this file to a Noori server. New backups are encrypted using the password you choose. Keep the password securely; Noori cannot recover it. Older unencrypted JSON backup files can still contain readable personal information; handle them carefully. Backup does not necessarily include every type of local data. You choose where Android saves or opens it, including a cloud storage provider installed on your device. The provider’s privacy rules apply.

Do not uninstall the app or clear its storage if you need to keep local information that has not been exported.

## 5. Retention and deletion

Local app information remains on your device until you remove it by clearing Noori's app storage, uninstalling the app, or using a relevant in-app removal control.

If you have a Noori Google account, you can delete the Firebase Authentication account from **More > Login / Account > Delete Noori account**. Noori will ask Google to verify your identity again before deleting the Firebase account. Account deletion removes the Noori authentication record. It does not delete your Google account.

Local bookmarks, Tasbih counts, prayer logs, settings and downloaded audio are separate from the Firebase account and remain on the device after account deletion. To remove those local records as well, clear Noori's app storage or uninstall the app.

You can also request account deletion outside the app by following the instructions in the [Noori Account Deletion page](https://github.com/azmainchowdhuryy-dev/islamic-app/blob/main/docs/DELETE_ACCOUNT.md).

## 6. Security

Noori keeps local app data in Android app-specific storage, offers password-protected backup and uses Google/Firebase for account authentication. No method of storage or transmission is completely risk-free. Protect your device with a screen lock and keep Android up to date.

## 7. Children's privacy

Noori is a general Islamic prayer and learning app. It is not designed to collect personal information from children. A parent or guardian who believes that a child has used Google Sign-In in Noori may contact us to request account deletion.

## 8. Changes to this policy

We may update this policy when app features or data practices change. The effective date at the top of this page will be updated when a revised policy is published.

## 9. Contact

For privacy questions or an external account-deletion request, contact:

- Email: [azmain93@gmail.com](mailto:azmain93@gmail.com)
- Phone: +880 1750-888880

Please do not send passwords, one-time verification codes or other sign-in credentials by email.
