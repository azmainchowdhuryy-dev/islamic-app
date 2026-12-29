# Noori content links and local reading tools
## Firebase release for Noori

The Android branch now declares the six English and Bengali App Links paths. Use the following commands from the repository root to rebuild the live site package. Use an empty staging directory for the ZIP contents.

```sh
python3 tool/noori_web.py --firebase
python3 tool/check_noori_web.py --firebase
cd build/noori-firebase
firebase deploy --only hosting --project noor-prayer-times-dua
```

The production build uses the public Play Console declaration in hosting/assetlinks.json, with credential sharing disabled. Update this file from Play Console after signing changes. Include the hidden public/.well-known directory. Inspect the HTTPS response before creating the website association in Play Console. Confirm a direct HTTP 200, application/json and the expected declaration. Test an internal Play-signed Android release on device before wider distribution.

The Firebase build excludes time-limited prayer tables and guides. Five supplication pages display the full cited Quran verse with QuranEnc sources instead of unsourced standalone translations. Seven DeenOne pages are reference-only until the original license notice is included. The single-certificate workflow below is for a separate unconfigured staging copy only. Do not use it to replace the production declaration.


This branch keeps the dashboard artwork and layout intact. More contains a cross-library search and a reading calendar. Customize Home has an optional reduced shortcut set. The Quran reader menu has separate translation and typeface choices. Availability of system fonts and Arabic glyph coverage varies by device. The ten card choices are color palettes on the same layout. The 9:16 option preserves complete passages, so long passages may appear small.

## Local checks

Use the project's Flutter 3.50.1 SDK. Run from the repository root.

```sh
flutter pub get
flutter test
flutter test tool/web_data_test.dart
python3 tool/noori_web.py
python3 tool/check_noori_web.py
bash tool/verify_brand_assets.sh
```

The export test derives 14 dated rows per city from the same prayer calculator and time zones as the app, plus the original four guides. Re-export and regenerate daily, serve a fresh directory atomically and monitor expiry. All times are defaults. Check local calculation conventions before publishing. Preview output in build/noori-web/preview.invalid is private by default and uses a reserved hostname. The open button and HTTPS association need an Android device and a configured host.

## Publishing prerequisites

Confirm ownership of an HTTPS hostname and permission for public web distribution of the texts, notes and media. The offline manifest checks bytes, chapter and verse coverage. It does not evaluate translation meaning, licensing or scholarly approval. In particular, five supplication records lack an explicit license note and translation source. Review quran-2-201, quran-3-8, quran-17-24, quran-20-114 and quran-25-74. Review citation formatting and Bengali text in English previews. The website has Bengali and English versions. App links from other UI locales currently use English web previews.

Obtain the public SHA-256 signing fingerprint from Play App Signing. Use the Play app signing certificate for the installed production app. No private key is required. Supply HOST and SHA256 in the shell.

```sh
python3 tool/noori_web.py --host "$HOST" --certificate "$SHA256"
python3 tool/check_noori_web.py "$HOST"
```

Serve the output directory at the HTTPS root. Include the hidden .well-known directory. Check that assetlinks.json returns JSON directly without a redirect. Check the canonical links and preview image. Verify the hostname in Search Console and submit sitemap.xml. Only after verification, run the following once on a clean review branch to add the six Android path filters and match the Dart host.

```sh
python3 tool/noori_web.py --host "$HOST" --certificate "$SHA256" --configure
```

Check the diff, run the tests again and verify the signed app on a physical Android device and Play Console. Test a fresh launch, a running app, first-run language setup, declined permissions, invalid references, and browser fallback. Check WhatsApp, Facebook and Chrome separately. Without the app, visitors can read the page and open Google Play. After installing, reopening the original link is supported by design. Automatic continuation on first install is not implemented.

## Privacy and measurement

Public examples can use a coarse campaign code like ?campaign=BD-MIR-01. Use campaign-level codes only. Exclude personal identifiers and individual religious activity. Web buttons pass utm_source and utm_campaign to Play using the referrer parameter. On configured builds the client reads a matching campaign label and keeps it locally. There is no upload endpoint or cross-device analytics. Review Play acquisition attribution and the privacy notice before enabling a real campaign. Hosting access logs can expose content paths. Disable unnecessary retention.

The calendar reads local explicit confirmations and recorded actions only. Quran confirmations use device dates. Prayer and deed records follow saved app dates, which can differ when traveling. No account or remote tracking is required. Compare aggregate installs and retained installs by source in Play Console when available. Keep device-local reading, prayer, search and personal dua data out of those reports.
