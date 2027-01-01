part of 'home_screen.dart';

/// Only the left side carries text. Keep the right side of every scene
/// free for the dome, minarets and sky, even on secondary slides.
Widget _buildCountdown(
  BuildContext context,
  PrayerCountdownItem displayedCountdown,
  AppStrings s,
  DailyPrayerTimes prayers,
  DailyPrayerTimes tomorrow, {
  required MapEntry<String, DateTime> pinned,
  required ValueListenable<DateTime> clock,
  required String? timeZone,
  required String Function(DateTime, AppStrings) format,
}) {
  final lang = s.lang;
  final isNextObligatory =
      displayedCountdown.statusKey == 'starts_in' &&
      const {
        'fajr',
        'dhuhr',
        'asr',
        'maghrib',
        'isha',
      }.contains(displayedCountdown.nameKey);
  final nextName = s.t(displayedCountdown.nameKey);
  // Adjacent slides can share a deadline but belong to different prayers.
  final prayerSky = switch (displayedCountdown.nameKey) {
    'fajr' || 'sunrise_window' => _PrayerSky.dawn,
    'asr' => _PrayerSky.afternoon,
    'maghrib' || 'sunset_window' => _PrayerSky.dusk,
    'isha' || 'tahajjud' => _PrayerSky.night,
    _ => _PrayerSky.day,
  };
  final (startLabel, sunriseLabel) = switch (lang) {
    'bn' => ('শুরু', 'সূর্যোদয়ে শেষ'),
    'ar' => ('البداية', 'النهاية عند الشروق'),
    'hi' => ('शुरू', 'सूर्योदय पर समाप्त'),
    'ur' => ('آغاز', 'طلوعِ آفتاب پر ختم'),
    _ => ('Starts', 'Ends at sunrise'),
  };
  String nextTime() {
    final result = format(pinned.value, s);
    if (lang == 'bn' && pinned.key == 'fajr' && pinned.value.hour < 12) {
      return 'ভোর ${result.replaceFirst(' AM', '')}';
    }
    return result;
  }

  final String shownTime;
  String? fajrEndTime;
  if (displayedCountdown.nameKey == 'fajr') {
    final scheduleDay =
        displayedCountdown.target == tomorrow.fajr ? tomorrow : prayers;
    shownTime = '$startLabel ${format(scheduleDay.fajr, s)}';
    fajrEndTime = '$sunriseLabel ${format(scheduleDay.sunrise, s)}';
  } else {
    final target = displayedCountdown.target;
    final value = format(target, s);
    shownTime =
        lang == 'bn' &&
                displayedCountdown.nameKey == 'tahajjud' &&
                displayedCountdown.statusKey == 'starts_in'
            ? "রাত ${value.split(' ').first} থেকে"
            : value;
  }
  final sceneDuration =
      MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 420);
  return Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 3),
    child: Container(
      key: const Key('next_prayer_arc'),
      decoration: const BoxDecoration(
        color: Color(0xFF08291F),
        borderRadius: BorderRadius.all(Radius.circular(18)),
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x6683a494)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: sceneDuration,
              layoutBuilder:
                  (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, if (current != null) current],
                  ),
              child: Stack(
                key: ValueKey('prayer_scene_${prayerSky.name}'),
                fit: StackFit.expand,
                children: [_MaghribMosqueArtwork(prayerSky)],
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              key: Key('prayer_scene_tint'),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF061E17),
                    Color(0xFF061E17),
                    Color(0x6609231A),
                    Color(0x0009231A),
                  ],
                  stops: [0, .30, .46, .60],
                ),
              ),
            ),
          ),
          Row(
            textDirection: TextDirection.ltr,
            children: [
              Expanded(
                flex: 53,
                child: _HomePrayerHeroText(
                  upcoming:
                      isNextObligatory
                          ? null
                          : '${s.t(pinned.key)}  ${nextTime()}',
                  tomorrow: pinned.value == tomorrow.fajr,
                  status:
                      isNextObligatory
                          ? (lang == 'bn'
                              ? 'পরবর্তী নামাজ:'
                              : lang == 'hi'
                              ? 'अगली नमाज़:'
                              : lang == 'ar'
                              ? 'الصلاة القادمة:'
                              : lang == 'ur'
                              ? 'اگلی نماز:'
                              : 'Next prayer:')
                          : s.t(displayedCountdown.statusKey),
                  prayer: nextName,
                  time: shownTime,
                  clock: clock,
                  timeZone: timeZone,
                  target: displayedCountdown.target,
                  strings: s,
                  detail:
                      fajrEndTime ??
                      (displayedCountdown.detailKey == null
                          ? null
                          : s.t(displayedCountdown.detailKey!)),
                  remainingLabel:
                      isNextObligatory
                          ? (lang == 'bn'
                              ? 'নামাজের জন্য বাকি'
                              : lang == 'hi'
                              ? 'बाकी समय'
                              : lang == 'ar'
                              ? 'الوقت المتبقي'
                              : lang == 'ur'
                              ? 'باقی وقت'
                              : 'Time remaining')
                          : null,
                ),
              ),
              const Spacer(flex: 47),
            ],
          ),
        ],
      ),
    ),
  );
}
