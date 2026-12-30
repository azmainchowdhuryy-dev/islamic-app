# Noori Ramadan 1448

Run the generator with KIT_FONTS set to two local Bengali and Latin font paths separated by a colon. Use Flutter test on tool/ramadan_kit_test.dart. Drafts go to build/ramadan1448. Each district has a calendar, story, first-day example and A4 PDF. The first day uses the app Hijri conversion at zero adjustment. The dataset uses Fajr and Maghrib at district coordinates, Karachi calculation and Asia/Dhaka local time. It does not represent an official timetable.

Run flutter test tool/web_data_test.dart then python tool/noori_web.py and python tool/check_noori_web.py for a local preview. Drafts are excluded from live builds. Before release compare each date, location, Fajr and Maghrib with the relevant published calendar, record differences and obtain local review. Repeat after moon sighting. Never publish an unreviewed export.

## Device checks

Test first-night Isha, last third, dawn, sunset, midnight, Eid and ±1 day adjustment. Use both widget sizes. Test denied permissions and battery saver on a locked device, reboot and change city. Meal notifications follow the home city. An optional subdistrict in the calendar applies only to the calendar. Confirm cancelling a reminder clears its pending times. Check a shared image and a printed QR on another phone. Check Urdu and Arabic direction and large type.

## Campaign measurement

Use the Play referrer campaign for each district and format. Keep click counts separate from installations. The private aggregate cohort report in tool/campaign requires a configured stream. Never upload worship history. Compare seven-day retention for mature cohorts before increasing spend. Replace seasonal listing images after Eid and retain Quran and prayer content.
