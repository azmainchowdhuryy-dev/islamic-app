# International prayer location review

- Language and location are chosen together on a fresh Android install. Existing
  installs are not prompted again. The Home location chip and Settings expose the
  same country and city/district picker. Search covers the bundled Bangla and
  English names (not a global address or GPS service).
- Includes Bangladesh's existing 64 districts and 69 city-centre choices across
  20 international country entries. Both Congo countries are explicitly named.
  Ramadan's existing Bangladesh upazila choices are retained. Coordinates are
  city-centre approximations, not mosque or neighbourhood coordinates.
- Use IANA local date and time for the selected city, not the country or device
  time zone. Home, Calendar, Ramadan and prayer alerts share the selected city
  and calculation preferences. Existing Bangladesh keys/defaults are unchanged.
  The international calculation method and Asr preference can be overridden per
  country from the Home prayer schedule. The Duha card's 9 AM cutoff and the
  next-day Fajr card's midnight cutoff use selected local time.
- City defaults are calculation presets, not guaranteed matches for every local
  authority. For example Urumqi uses Beijing time in this catalog. Local published
  start times are a better reference than mosque congregation times. Official
  sample checked: [Singapore MUIS prayer timetable](https://www.muis.gov.sg/resources/islamic-calendar/),
  1 January 2026, within five minutes for all six displayed times.
- Before expanding Play availability: compare additional dates with the
  relevant local timetables (including Ramadan and high-latitude summer days),
  verify actual Android notification delivery after a city change and time-zone
  transition, and exercise a real upgrade install without resetting data.
  No APK, Play release or physical phone result is implied by Flutter tests.
