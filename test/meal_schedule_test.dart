import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/core/services/ramadan_schedule.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/ramadan/widgets/ramadan_dashboard_widgets.dart';

void main() {
  const city = HomeCity(
    id: 'dhaka',
    nameBn: 'ঢাকা',
    nameEn: 'Dhaka',
    lat: 23.8103,
    lng: 90.4125,
  );
  test(
    'Opt in, local time, first night, moon offset, expiry and cancellation',
    () async {
      SharedPreferences.setMockInitialValues({'lang': 'en'});
      final p = await SharedPreferences.getInstance();
      final start = ramadanStart(DateTime.utc(2027, 1), 0)!;
      final now = start.subtract(const Duration(days: 1));
      expect(mealAlerts(p, city, now), isEmpty);
      for (final e in mealLeads.entries) {
        await p.setInt('meal_${e.key}', e.value.first);
      }
      final notices = mealAlerts(p, city, now);
      expect(notices.first.title, 'Tarawih after Isha');
      expect(notices.first.time.location.name, 'Asia/Dhaka');
      expect(
        notices.where((n) => n.title == 'Iftar').first.time.day,
        start.day,
      );
      expect(notices[3].time.difference(notices[2].time).inMinutes, 25);
      await p.setInt('hijri_offset', 1);
      expect(
        mealAlerts(
          p,
          city,
          now,
        ).where((n) => n.title == 'Iftar').first.time.day,
        now.day,
      );
      expect(mealAlerts(p, city, start.add(const Duration(days: 31))), isEmpty);
      for (final k in mealLeads.keys) {
        await p.remove('meal_$k');
      }
      expect(mealEnabled(p), false);
    },
  );
}
