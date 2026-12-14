# islamic-app
Islamic educational app for Sadaqah Jariyah. Flutter + Riverpod, offline-first.

## নিয়ম
- হাদিস/দোয়া/৯৯ নামের কনটেন্ট `assets/data/*.json`-এ থাকবে; `verified: true` না হলে অ্যাপে দেখাবে না।
- কনটেন্ট যাচাই ছাড়া কখনো `verified: true` করা যাবে না।

## Release and privacy documents

- [Authentication setup](docs/AUTH_SETUP.md)
- [Privacy Policy](docs/PRIVACY_POLICY.md)
- [Account deletion instructions](docs/DELETE_ACCOUNT.md)
- [Play Store Data Safety preparation](docs/PLAY_STORE_DATA_SAFETY.md)
- [Play Store release checklist](docs/PLAY_STORE_RELEASE_CHECKLIST.md)
- [Play Store listing draft](docs/PLAY_STORE_LISTING_DRAFT.md)

## চালানো
flutter pub get && flutter run

## Geographic data
The additional Bangladesh district records and reference coordinates in `assets/data/cities_bd.json` use Open Admin Data's [Bangladesh Administrative Divisions dataset](https://github.com/open-admin-data/bangladesh-administrative-divisions), licensed under CC BY 4.0. Coordinates are representative district reference points and are not precise user-location coordinates.


The Mirzapur, Tangail town reference point is from [GeoNames](https://www.geonames.org/1185165/mirzapur.html) (CC BY 4.0). This is a calculation reference point, not a device location.

## Quran division index
The offline Juz and Madina page offsets are derived from [Tanzil Quran Metadata](https://tanzil.net/docs/quran_metadata) under the Creative Commons Attribution (CC BY) license identified in the source XML. Noor converted the published XML boundaries to zero-based JSON offsets; this metadata contains no translation.
