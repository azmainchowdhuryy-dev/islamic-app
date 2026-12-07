import 'package:adhan/adhan.dart';

import 'package:timezone/timezone.dart' as tz;

import '../../../core/time/prayer_clock.dart';

enum PrayerCalculation {
  karachi,
  muslimWorldLeague,
  egyptian,
  dubai,
  ummAlQura,
  northAmerica,
  singapore,
  qatar,
}

PrayerCalculation suggestedPrayerCalculation(String country) =>
    switch (country) {
      'BD' || 'IN' || 'PK' || 'LK' || 'NP' => PrayerCalculation.karachi,
      'SA' => PrayerCalculation.ummAlQura,
      'AE' => PrayerCalculation.dubai,
      'QA' => PrayerCalculation.qatar,
      'EG' || 'SD' => PrayerCalculation.egyptian,
      'SG' => PrayerCalculation.singapore,
      'US' || 'CA' => PrayerCalculation.northAmerica,
      _ => PrayerCalculation.muslimWorldLeague,
    };

String prayerPreferenceKey(String base, String country) =>
    country == 'BD' ? base : '${base}_$country';

bool suggestedHanafi(String country) =>
    const {'BD', 'IN', 'PK', 'NP'}.contains(country);

class DailyPrayerTimes {
  final DateTime fajr;
  final DateTime sunrise;
  final DateTime dhuhr;
  final DateTime asr;
  final DateTime maghrib;
  final DateTime isha;

  const DailyPrayerTimes({
    required this.fajr,
    required this.sunrise,
    required this.dhuhr,
    required this.asr,
    required this.maghrib,
    required this.isha,
  });

  factory DailyPrayerTimes.calculate({
    required double latitude,
    required double longitude,
    required DateTime date,
    required bool hanafi,
    required PrayerCalculation method,
    String? timeZone,
  }) {
    final coordinates = Coordinates(latitude, longitude);
    final components = DateComponents(date.year, date.month, date.day);
    final params = _parameters(method);
    params.madhab = hanafi ? Madhab.hanafi : Madhab.shafi;
    if (timeZone != null && latitude.abs() > 48) {
      params.highLatitudeRule = HighLatitudeRule.seventh_of_the_night;
    }
    final zone = timeZone == null ? null : prayerZone(timeZone);
    DateTime display(DateTime value) =>
        zone == null ? value : tz.TZDateTime.from(value, zone);
    final times = PrayerTimes(
      coordinates,
      components,
      params,
      utcOffset: zone == null ? const Duration(hours: 6) : Duration.zero,
    );
    return DailyPrayerTimes(
      fajr: display(times.fajr),
      sunrise: display(times.sunrise),
      dhuhr: display(times.dhuhr),
      asr: display(times.asr),
      maghrib: display(times.maghrib),
      isha: display(times.isha),
    );
  }

  /// Hadith-based Isha deadline: the midpoint of the night from Maghrib
  /// until the following Fajr. This is not 12:00 AM by the civil clock.
  static DateTime ishaEndTime(DateTime maghrib, DateTime nextFajr) {
    final night = nextFajr.difference(maghrib);
    if (night.inSeconds <= 0) {
      throw ArgumentError('The next Fajr must be after Maghrib.');
    }
    return maghrib.add(Duration(seconds: (night.inSeconds / 2).round()));
  }

  /// Returns the last valid time for a prayer period shown in the Home schedule.
  /// Fajr ends at sunrise. Isha ends at Islamic midnight, halfway from
  /// Maghrib to the following Fajr. Other periods end one minute before
  /// the next prayer begins.
  static DateTime prayerEndTime({
    required String prayerKey,
    required DateTime nextPrayer,
    required DateTime sunrise,
    required DateTime maghrib,
    required DateTime nextFajr,
  }) {
    if (prayerKey == 'fajr') return sunrise;
    if (prayerKey == 'isha') return ishaEndTime(maghrib, nextFajr);
    return nextPrayer.subtract(const Duration(minutes: 1));
  }

  /// Start of the final third of the night, used as the Tahajjud
  /// countdown milestone. The night runs from Maghrib to the following Fajr.
  static DateTime tahajjudStart(DateTime maghrib, DateTime nextFajr) {
    final night = nextFajr.difference(maghrib);
    if (night.inSeconds <= 0) {
      throw ArgumentError('The next Fajr must be after Maghrib.');
    }
    return maghrib.add(Duration(seconds: (night.inSeconds * 2 / 3).round()));
  }

  /// Duha begins after the sun has risen by approximately one spear-length.
  /// Duha begins when the fifteen-minute sunrise restriction has ended.
  static DateTime duhaStart(DateTime sunrise) =>
      sunrise.add(const Duration(minutes: 15));

  static CalculationParameters _parameters(PrayerCalculation method) {
    switch (method) {
      case PrayerCalculation.karachi:
        return CalculationMethod.karachi.getParameters();
      case PrayerCalculation.muslimWorldLeague:
        return CalculationMethod.muslim_world_league.getParameters();
      case PrayerCalculation.egyptian:
        return CalculationMethod.egyptian.getParameters();
      case PrayerCalculation.ummAlQura:
        return CalculationMethod.umm_al_qura.getParameters();
      case PrayerCalculation.northAmerica:
        return CalculationMethod.north_america.getParameters();
      case PrayerCalculation.singapore:
        return CalculationMethod.singapore.getParameters();
      case PrayerCalculation.qatar:
        return CalculationMethod.qatar.getParameters();
      case PrayerCalculation.dubai:
        return CalculationMethod.dubai.getParameters();
    }
  }

  List<MapEntry<String, DateTime>> entries() => [
    MapEntry('fajr', fajr),
    MapEntry('dhuhr', dhuhr),
    MapEntry('asr', asr),
    MapEntry('maghrib', maghrib),
    MapEntry('isha', isha),
  ];
}

/// A single live countdown shown in the Home prayer card.
class PrayerCountdownItem {
  final String nameKey;
  final String statusKey;
  final DateTime target;
  final bool isProhibited;
  final bool isImminent;
  final String? detailKey;

  const PrayerCountdownItem({
    required this.nameKey,
    required this.statusKey,
    required this.target,
    this.isProhibited = false,
    this.isImminent = false,
    this.detailKey,
  });
}

/// Selects the relevant Home countdown milestones for the current time.
class PrayerCountdownPlan {
  final List<PrayerCountdownItem> items;

  const PrayerCountdownPlan(this.items);

  factory PrayerCountdownPlan.calculate({
    required DateTime now,
    required DailyPrayerTimes yesterday,
    required DailyPrayerTimes today,
    required DailyPrayerTimes tomorrow,
    int sunriseProhibitedMinutes = 15,
    int zenithProhibitedMinutes = 10,
    int sunsetProhibitedMinutes = 15,
  }) {
    PrayerCountdownItem item(
      String name,
      String status,
      DateTime target, {
      bool prohibited = false,
      bool imminent = false,
      String? detail,
    }) => PrayerCountdownItem(
      nameKey: name,
      statusKey: status,
      target: target,
      isProhibited: prohibited,
      isImminent: imminent,
      detailKey: detail,
    );

    PrayerCountdownPlan pair(
      PrayerCountdownItem first,
      PrayerCountdownItem second,
    ) => PrayerCountdownPlan([first, second]);

    final beforeTodayFajr = now.isBefore(today.fajr);
    final nightMaghrib = beforeTodayFajr ? yesterday.maghrib : today.maghrib;
    final nextFajr = beforeTodayFajr ? today.fajr : tomorrow.fajr;
    final tahajjudStart = DailyPrayerTimes.tahajjudStart(
      nightMaghrib,
      nextFajr,
    );
    final ishaEndTime = DailyPrayerTimes.ishaEndTime(
      today.maghrib,
      tomorrow.fajr,
    );
    final sunriseEnd = today.sunrise.add(
      Duration(minutes: sunriseProhibitedMinutes),
    );
    final duhaStart = DailyPrayerTimes.duhaStart(today.sunrise);
    // Home uses Bangladesh wall-clock time. This is a display cutoff only;
    // Duha still ends at the calculated zenith window, not at 9 AM.
    final showDuha = now.hour < 9;
    final dhuhrStart = item('dhuhr', 'starts_in', today.dhuhr);
    final zenithStart = today.dhuhr.subtract(
      Duration(minutes: zenithProhibitedMinutes),
    );
    final sunsetStart = today.maghrib.subtract(
      Duration(minutes: sunsetProhibitedMinutes),
    );

    // Midnight through Fajr uses yesterday's Maghrib and today's Fajr.
    if (beforeTodayFajr) {
      if (now.isBefore(tahajjudStart)) {
        return pair(
          item('tahajjud', 'starts_in', tahajjudStart),
          item('fajr', 'starts_in', today.fajr),
        );
      }
      return pair(
        item('tahajjud', 'ends_in', today.fajr),
        item('fajr', 'starts_in', today.fajr),
      );
    }

    if (now.isBefore(today.sunrise)) {
      return pair(
        item(
          'fajr',
          'ends_in',
          today.sunrise,
          imminent:
              !now.isBefore(today.sunrise.subtract(const Duration(minutes: 5))),
          detail:
              !now.isBefore(today.sunrise.subtract(const Duration(minutes: 5)))
                  ? 'sunrise_window'
                  : null,
        ),
        showDuha ? item('duha', 'starts_in', duhaStart) : dhuhrStart,
      );
    }

    if (now.isBefore(sunriseEnd)) {
      return pair(
        item(
          'prohibited_time',
          'ends_in',
          sunriseEnd,
          prohibited: true,
          detail: 'sunrise_window',
        ),
        showDuha ? item('duha', 'starts_in', duhaStart) : dhuhrStart,
      );
    }

    if (now.isBefore(duhaStart)) {
      return PrayerCountdownPlan([
        if (showDuha) item('duha', 'starts_in', duhaStart),
        dhuhrStart,
      ]);
    }

    if (now.isBefore(zenithStart)) {
      if (!showDuha) {
        return PrayerCountdownPlan([
          if (!now.isBefore(zenithStart.subtract(const Duration(minutes: 5))))
            item(
              'prohibited_time',
              'starts_in',
              zenithStart,
              imminent: true,
              detail: 'zenith_window',
            ),
          dhuhrStart,
        ]);
      }
      return pair(
        item(
          'duha',
          'ends_in',
          zenithStart,
          imminent:
              !now.isBefore(zenithStart.subtract(const Duration(minutes: 5))),
          detail:
              !now.isBefore(zenithStart.subtract(const Duration(minutes: 5)))
                  ? 'zenith_window'
                  : null,
        ),
        item('dhuhr', 'starts_in', today.dhuhr),
      );
    }

    if (now.isBefore(today.dhuhr)) {
      return pair(
        item(
          'prohibited_time',
          'ends_in',
          today.dhuhr,
          prohibited: true,
          detail: 'zenith_window',
        ),
        item('dhuhr', 'starts_in', today.dhuhr),
      );
    }

    if (now.isBefore(today.asr)) {
      return pair(
        item('dhuhr', 'ends_in', today.asr),
        item('asr', 'starts_in', today.asr),
      );
    }

    if (now.isBefore(sunsetStart)) {
      return pair(
        item(
          'asr',
          'ends_in',
          today.maghrib,
          imminent:
              !now.isBefore(sunsetStart.subtract(const Duration(minutes: 5))),
          detail:
              !now.isBefore(sunsetStart.subtract(const Duration(minutes: 5)))
                  ? 'sunset_window'
                  : null,
        ),
        item('maghrib', 'starts_in', today.maghrib),
      );
    }

    if (now.isBefore(today.maghrib)) {
      return pair(
        item(
          'prohibited_time',
          'ends_in',
          today.maghrib,
          prohibited: true,
          detail: 'sunset_window',
        ),
        item('maghrib', 'starts_in', today.maghrib),
      );
    }

    if (now.isBefore(today.isha)) {
      return pair(
        item('maghrib', 'ends_in', today.isha),
        item('isha', 'starts_in', today.isha),
      );
    }

    // Before civil midnight, tomorrow's Fajr stays in the schedule only.
    // Countdown cards show exactly one Tahajjud milestone at a time.
    return PrayerCountdownPlan([
      if (now.isBefore(ishaEndTime)) item('isha', 'ends_in', ishaEndTime),
      if (now.isBefore(tahajjudStart))
        item('tahajjud', 'starts_in', tahajjudStart)
      else
        item('tahajjud', 'ends_in', nextFajr),
    ]);
  }
}
