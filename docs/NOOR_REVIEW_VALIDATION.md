# Noor: December 14 review validation

## Prayer-time spot-check (December 14, 2026)

Local wall-clock values in Fajr, Dhuhr, Asr, Maghrib, Isha order. These are beginning-of-waqt calendars, not mosque congregation times. Noor results are from the same calculator/reminder planner used by the app. The comparator sites publish independently calculated calendars; this is not official authority certification.

| Location & method | Noor | Published comparison | Difference |
| --- | --- | --- | --- |
| Mirzapur, Tangail, Karachi/Hanafi (UTC+6) | 05:13 / 11:55 / 15:38 / 17:14 / 18:35 | [SocialBangla](https://socialbangla.com/salat-times/tangail/mirzapur): 05:13 / 11:55 / 15:39 / 17:14 / 18:35 | Asr 1 min earlier |
| Riyadh, Umm al-Qura (UTC+3) | 05:06 / 11:48 / 14:47 / 17:06 / 18:36 | [Mumin](https://muminapp.com/en/prayer-times/saudi-arabia/riyadh): 05:06 / 11:48 / 14:47 / 17:06 / 18:36 | Matches this published calculator for this date |
| Dubai, Dubai profile (UTC+4) | 05:33 / 12:16 / 15:14 / 17:34 / 18:54 | [PrayerWaqt](https://prayerwaqt.com/prayer-times/united-arab-emirates/dubai/): 05:33 / 12:16 / 15:12 / 17:34 / 18:54 | Asr 2 min later |

Do not apply a manual offset from this single-day comparison. For a release decision, compare multiple days with the authoritative local schedules, including [Umm al-Qura](https://www.ummulqura.org.sa/en/prayer-times) and [Dubai IACAD](https://eservices.iacad.gov.ae/prayer-time).

## Still required on a real Android device before production

- With reminders enabled, verify selected-city local scheduling, Fajr across midnight, reboot, cold notification tap and battery saver. Android inexact delivery may be delayed even when the app schedule is correct.
- In airplane mode, open a bundled and a saved surah, navigate Juz/page indexes, play downloaded full-surah audio and verify streamed ayah errors, pause/resume and correct share references. Undownloaded verses still need an internet connection.
- Update in place from the current Play test track on a spare device and verify bookmarks, settings, prayers and Tasbih counts persist. Test notification and account deletion using a disposable account. Reconcile [Data Safety](PLAY_STORE_DATA_SAFETY.md) with the exact signed AAB.
