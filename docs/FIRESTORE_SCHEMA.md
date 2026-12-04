# Noor Firestore Database Structure

Status: Proposed schema for implementation. This document does not deploy or change Firebase rules.

## Design principles

- All user-owned data is stored below `users/{uid}`, where `uid` is the Firebase Authentication UID.
- A signed-in user may read and write only their own documents.
- Do not copy public Quran, Hadith, Dua, prayer-time calculation data, or other shared content into every user's database. Keep public content in the app's bundled data or a separately managed public collection if needed later.
- Use stable content identifiers for bookmarks, not full copies of content.
- Store timestamps as Firestore Timestamp values. Store the user's local calendar date separately as an ISO date string (`YYYY-MM-DD`) so daily records remain stable across time zones.
- Keep authentication optional. The app should continue to support its offline/local experience without signing in.

## Collections

### `users/{uid}` — profile document

Suggested fields:
- `displayName`: string, optional
- `photoUrl`: string, optional
- `authProvider`: string, e.g. `google.com` or `phone`
- `createdAt`: Timestamp
- `updatedAt`: Timestamp
- `lastSeenAt`: Timestamp, optional

Do not store passwords, OTPs, ID tokens, or phone verification codes in Firestore. Firebase Authentication manages credentials.

### `users/{uid}/bookmarks/{bookmarkId}`

Suggested fields:
- `contentType`: string enum: `surah`, `ayah`, `hadith`, `dua`, `name_of_allah`
- `contentId`: stable ID from the app's bundled content, e.g. a surah/ayah reference or hadith/dua ID
- `createdAt`: Timestamp

Use a deterministic document ID where practical, such as `{contentType}_{contentId}`, to prevent duplicate bookmarks. The app resolves the actual Arabic and translated text from its local content catalog.

### `users/{uid}/prayer_logs/{date}`

Document ID is the user's local date in `YYYY-MM-DD` format.

Suggested fields:
- `date`: string, ISO local date
- `completedPrayers`: array of prayer keys from `fajr`, `dhuhr`, `asr`, `maghrib`, `isha`
- `updatedAt`: Timestamp

Only store completion state. Prayer times themselves are calculated locally from date, selected district/coordinates, and calculation settings.

### `users/{uid}/daily_amol_logs/{date}`

Document ID is the user's local date in `YYYY-MM-DD` format.

Suggested fields:
- `date`: string, ISO local date
- `completedAmolIds`: array of stable IDs from the app's daily-amol catalog
- `updatedAt`: Timestamp

### `users/{uid}/tasbih_sessions/{sessionId}`

Suggested fields:
- `tasbihId`: stable ID for the selected dhikr
- `count`: integer, non-negative
- `target`: integer, optional
- `startedAt`: Timestamp
- `updatedAt`: Timestamp
- `completedAt`: Timestamp, optional

The current active counter may also be cached locally for immediate offline use. Sync changes when connectivity is available.

### `users/{uid}/settings/private` — private settings document

Suggested fields:
- `languageCode`: `bn` or `en`
- `themeMode`: `light`, `dark`, or `system`
- `districtId`: stable district ID from the app's district list
- `prayerNotificationsEnabled`: boolean
- `morningEveningRemindersEnabled`: boolean
- `updatedAt`: Timestamp

Do not store derived prayer times here. Recalculate them locally.

## Security rules requirements

The eventual Firestore rules must:
1. Require authentication for all user data.
2. Allow access only when `request.auth.uid == uid`.
3. Validate allowed fields and types for each document.
4. Prevent clients from writing server-managed fields such as account creation metadata where appropriate.
5. Deny all access by default outside the explicitly allowed user paths.

These rules must be reviewed and tested in the Firebase Emulator or Rules Playground before production deployment. This document is a schema plan only, not a deployed security configuration.

## Offline and synchronization behavior

- Keep the current local-first experience. Core prayer-time calculations and bundled Quran/Hadith/Dua content should work without network access.
- When signed out, keep personal data locally on the device.
- After sign-in, sync the user's data to their UID namespace.
- Resolve conflicts per record using an explicit updated timestamp and a documented merge policy. Do not blindly overwrite newer cloud data with stale local data.
- Sign-out must not delete the user's cloud data. Local account-switching behavior must prevent one user's cached data from appearing in another user's session.

## Implementation order

1. Add Firebase packages and initialize Firebase in Flutter.
2. Add Authentication flows and expose the current UID.
3. Add Firestore repository/services for bookmarks, prayer logs, daily amol logs, tasbih, and settings.
4. Add offline-aware synchronization and account-switching safeguards.
5. Write and test restrictive Firestore security rules.
6. Test signed-out, signed-in, offline, reconnect, and account-switching scenarios.
