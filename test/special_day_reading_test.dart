import 'package:flutter_test/flutter_test.dart';
import 'package:hijri_date_time/hijri_date_time.dart';
import 'package:islamic_app/features/home/services/special_day_reading.dart';

SpecialDayReading? reading(DateTime date, {int hour = 12, int offset = 0}) {
  DateTime at(int h) => DateTime.utc(date.year, date.month, date.day, h);
  return specialDayReading(
    now: at(hour),
    maghrib: at(18),
    fajr: at(5),
    hijriOffset: offset,
  );
}

DateTime hijri(int month, int day) =>
    HijriDateTime(1448, month: month, day: day).toGregorian();

void main() {
  test(
    'ordinary Friday selects Jumuah and ordinary weekdays rotate normally',
    () {
      expect(reading(DateTime(2026, 12, 11)), SpecialDayReading.friday);
      expect(SpecialDayReading.friday.ayah?.surah, 62);
      expect(SpecialDayReading.friday.ayah?.verse, 9);
      expect(reading(DateTime(2026, 12, 8)), isNull);
    },
  );

  test('Ramadan and the ten-night reminder follow local sunset and dawn', () {
    final early = hijri(9, 20);
    final morning = hijri(9, 21);
    expect(reading(early, hour: 17), isNot(SpecialDayReading.qadr));
    expect(reading(early, hour: 18), SpecialDayReading.qadr);
    expect(reading(morning, hour: 4), SpecialDayReading.qadr);
    expect(reading(morning, hour: 5), isNot(SpecialDayReading.qadr));
    expect(reading(hijri(10, 1), hour: 1), SpecialDayReading.eidAlFitr);
    expect(SpecialDayReading.qadr.hadith?.reference, '2017');
  });

  test('Hijri occasions honor the selected manual day adjustment', () {
    expect(reading(hijri(1, 9), offset: 1), SpecialDayReading.ashura);
    expect(reading(hijri(12, 9), offset: -1), SpecialDayReading.dhulHijjah);
    expect(reading(hijri(12, 9)), SpecialDayReading.arafah);
    expect(reading(hijri(12, 9), offset: 1), SpecialDayReading.eidAlAdha);
    expect(reading(hijri(12, 11)), isNot(SpecialDayReading.dhulHijjah));
  });

  test('both Eid cards use the fasting prohibition, not the Arafah text', () {
    for (final eid in [
      SpecialDayReading.eidAlFitr,
      SpecialDayReading.eidAlAdha,
    ]) {
      expect(eid.hadith?.reference, '1991–1992');
      expect(eid.hadith?.banglaTranslation, contains('নিষেধ'));
    }
  });
}
