# Private campaign retention

Use a new private Google Sheet. Paste Noori.gs into its bound Apps Script editor, enable the Analytics Data advanced service (v1beta) and enter script properties GA4_PROPERTY_ID, ANDROID_STREAM_ID and GA4_TIMEZONE from the linked GA4 Android stream and property. Use the GA4 property ID, never the Firebase project number. The account must have reporting access. Set the script timezone to match the property. Run refreshNoori manually and verify against GA4 before running enableDailyNoori once. Remove the refreshNoori trigger to stop scheduling.

The report reads aggregate data only. It neither installs an SDK nor enables collection. Check that the Android stream receives consented first sessions with campaign attribution before relying on it. This is a separate private report, not an automatic import into the offline HTML dashboard. Never paste tokens into the app or Firebase Hosting. Use Play acquisition reports separately for installs. GA4 first-session users, link clicks and Play installs count different actions.

The sheet refreshes 32 daily cohorts through two days ago. Percentages use the same campaign and cohort's active users on day zero. Empty cells are unavailable, absent or immature, never inferred zeroes. An empty, truncated or thresholded response can prevent refresh. Check the timestamp. This rolling report is not an archive. Test processing locally with node tool/campaign/check.cjs.

References: https://developers.google.com/analytics/devguides/reporting/data/v1/advanced and https://developers.google.com/analytics/devguides/reporting/data/v1/api-schema

## Play campaign ranking without an analytics SDK

Use a private blank Google Sheet with Noori.gs as a bound script. Run prepareNooriPlay once. No GA4 service or property is needed for these two Play functions. Copy values from one Play Console store listing acquisition report grouped by UTM campaign, with the same dates and filters for every row. Paste values only below the Play input headers. Use ISO dates, one campaign code per row, and numeric visitor and acquisition counts. Exclude total, unknown and suppressed rows. Replace all prior input rows when changing periods.

Run refreshNooriPlay to rank campaigns by acquisitions. A blank conversion rate means no visitors. The timestamp records the last successful calculation. This is a manual snapshot of attributed listing acquisitions. It cannot identify returning users, count all installs or attribute untagged traffic. Do not enter personal information.
