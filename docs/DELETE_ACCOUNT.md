# Noor: Request Account Deletion

This page explains how to delete a Noor: Prayer Times & Dua account. Noor sign-in is optional and currently uses Google Sign-In with Firebase Authentication.

## Delete your account inside Noor

1. Open Noor.
2. Open **More**.
3. Select **Login / Account**.
4. Select **Delete Noor account**.
5. Confirm the request.
6. Complete the Google identity check when prompted.

Noor then deletes the Firebase Authentication record for that Noor account. Your Google account itself is not deleted.

## Request deletion outside the app

You can request deletion without opening Noor:

1. Email [azmain93@gmail.com](mailto:azmain93@gmail.com?subject=Noor%20account%20deletion%20request) from the Google email address used to sign in to Noor.
2. Use the subject **Noor account deletion request**.
3. In the message, state that you want your Noor account deleted and include the Google sign-in email address for the Noor account.
4. Do not include your Google password, one-time codes or other credentials.

The Noor developer will verify the request and initiate deletion of the matching Firebase Authentication account within 30 days. Firebase states that authentication IP logs are kept for a few weeks and that other authentication information is removed from its live and backup systems within up to 180 days after the account deletion request is processed. We may reply to the same email if we need to confirm ownership. Noor does not maintain a separate cloud database of bookmarks, Tasbih counts, prayer logs or preferences.

## What is deleted and what remains

Deleting your Noor account removes its Firebase Authentication user record. It does not delete your Google account.

The app's bookmarks, Tasbih counts, prayer tracker, Quran reading activity, preferences, cached text and downloaded audio are stored locally on your Android device and are not linked to the Firebase account. They remain on the device after account deletion.

To remove local Noor data as well, clear Noor's app storage in Android settings or uninstall Noor. Clearing app storage removes the app's local information from that device.

For more information, read the [Noor Privacy Policy](https://github.com/azmainchowdhuryy-dev/islamic-app/blob/main/docs/PRIVACY_POLICY.md).

## Contact

Email: [azmain93@gmail.com](mailto:azmain93@gmail.com)
