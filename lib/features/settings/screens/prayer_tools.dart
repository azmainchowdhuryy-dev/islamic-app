import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/time/prayer_clock.dart';
import '../../../core/localization/bn_digits.dart';
import '../../home/models/home_city.dart';

const obligatory = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
const namesBn = ['ফজর', 'যোহর', 'আসর', 'মাগরিব', 'এশা'];
const namesEn = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

class PrayerTools extends StatefulWidget {
  const PrayerTools(this.prefs, this.bn, {super.key});
  final SharedPreferences prefs;
  final bool bn;
  @override
  State<PrayerTools> createState() => _ToolsState();
}

class _ToolsState extends State<PrayerTools> {
  final service = NoorNotificationService.instance;
  bool busy = false;
  Future<void> run(Future<bool> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    var ok = false;
    try {
      ok = await action();
      await service.syncFromPreferences(widget.prefs);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? (widget.bn ? 'সম্পন্ন' : 'Done')
              : (widget.bn
                  ? 'অনুমতি ও সেটিংস পরীক্ষা করুন'
                  : 'Check permissions and settings'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.bn, p = widget.prefs;
    return ExpansionTile(
      title: Text(b ? 'ওয়াক্ত ও রিমাইন্ডার সেটিংস' : 'Prayer alert settings'),
      children: [
        if (p.getBool('notifications_prayer_enabled') == true) ...[
          for (var i = 0; i < 5; i++)
            SwitchListTile(
              title: Text((b ? namesBn : namesEn)[i]),
              value: p.getBool('alert_${obligatory[i]}') ?? true,
              onChanged:
                  busy
                      ? null
                      : (v) =>
                          run(() => p.setBool('alert_${obligatory[i]}', v)),
            ),
          ListTile(
            title: Text(b ? 'কত মিনিট আগে' : 'Minutes before prayer'),
            trailing: DropdownButton<int>(
              value: p.getInt('alert_lead') ?? 0,
              items: [
                for (final n in [0, 5, 10, 15])
                  DropdownMenuItem(
                    value: n,
                    child: Text(localizeDigits(n, b ? 'bn' : 'en')),
                  ),
              ],
              onChanged:
                  busy ? null : (n) => run(() => p.setInt('alert_lead', n!)),
            ),
          ),
        ],
        ListTile(
          leading: const Icon(Icons.alarm),
          title: Text(
            b ? 'সঠিক সময়ে অ্যালার্মের অনুমতি' : 'Allow exact alarms',
          ),
          subtitle: Text(
            b
                ? 'অনুমতি না দিলে রিমাইন্ডারে দেরি হতে পারে।'
                : 'Without permission alerts can be delayed.',
          ),
          onTap: busy ? null : () => run(service.requestExact),
        ),
        TextButton(
          onPressed: busy ? null : () => run(() => service.testAlert(b)),
          child: Text(b ? 'রিমাইন্ডার পরীক্ষা করুন' : 'Send a test reminder'),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: Text(
            b
                ? 'ফোনের হোম স্ক্রিন চেপে ধরে Widgets থেকে Noori যোগ করুন। ৩০ দিনের মধ্যে অ্যাপ খুলে সময়সূচি হালনাগাদ করুন।'
                : 'Long press the Android home screen, select Widgets and add Noori. Open the app within 30 days to refresh schedules.',
          ),
        ),
      ],
    );
  }
}

class PersonalReport extends StatefulWidget {
  const PersonalReport(this.prefs, this.bn, {super.key});
  final SharedPreferences prefs;
  final bool bn;
  @override
  State<PersonalReport> createState() => _ReportState();
}

class _ReportState extends State<PersonalReport> {
  int days = 7;
  late final cities = loadPrayerCountries();
  @override
  Widget build(BuildContext context) {
    final p = widget.prefs, b = widget.bn;
    String digits(int i) => localizeDigits(i, b ? 'bn' : 'en');
    return Scaffold(
      appBar: AppBar(title: Text(b ? 'আমার আমল' : 'My worship')),
      body: FutureBuilder(
        future: cities,
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return const Center(child: Icon(Icons.error_outline));
          if (!snapshot.hasData)
            return const Center(child: CircularProgressIndicator());
          final city =
              snapshot.data!
                  .expand((x) => x.cities)
                  .where((x) => x.id == p.getString('home_city'))
                  .firstOrNull;
          final now = prayerClock(DateTime.now(), city?.timeZone);
          int prayer = 0, quran = 0, dhikr = 0;
          final counts = <int>[];
          for (int i = days - 1; i >= 0; i--) {
            final date = prayerDate(now, -i).toIso8601String().substring(0, 10);
            final done =
                (p.getStringList('prayer_tracker_$date') ?? [])
                    .toSet()
                    .intersection(obligatory.toSet())
                    .length;
            counts.add(done);
            prayer += done;
            final amal = p.getStringList('daily_amal_$date') ?? [];
            if (amal.contains('quran') ||
                (p.getStringList('quran_activity_ayahs_$date') ?? [])
                    .isNotEmpty)
              quran++;
            if (amal.any(const {'morning', 'evening', 'istighfar'}.contains))
              dhikr++;
          }
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(
                b
                    ? 'ব্যক্তিগত • গত ${digits(days)} দিন'
                    : 'Private • Last $days days',
              ),
              Row(
                children: [
                  for (final n in [7, 30])
                    TextButton(
                      onPressed: () => setState(() => days = n),
                      child: Text(b ? '${digits(n)} দিন' : '$n days'),
                    ),
                ],
              ),
              Text(b ? 'দৈনিক নামাজ • সর্বোচ্চ ৫' : 'Daily prayers • out of 5'),
              SizedBox(
                height: 120,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final n in counts)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          height: 2 + 22.0 * n,
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(b ? 'শুরু' : 'Start'),
                  Text(b ? 'আজ' : 'Today'),
                ],
              ),
              for (final row in [
                (b ? 'নামাজ' : 'Prayers', prayer, days * 5),
                (b ? 'কুরআন পাঠের দিন' : 'Days reading Quran', quran, days),
                (b ? 'জিকিরের দিন' : 'Days with dhikr', dhikr, days),
              ])
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          '${row.$1}   ${digits(row.$2)} / ${digits(row.$3)}',
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(value: row.$2 / row.$3),
                      ],
                    ),
                  ),
                ),
              const Divider(),
              Text(
                b
                    ? 'স্থানীয় জামাতের সময় • নিজের দেওয়া তথ্য'
                    : 'Local congregation times • manual',
              ),
              for (var i = 0; i < 5; i++)
                Builder(
                  builder: (context) {
                    final key =
                        'jamaat_${city?.id ?? "dhaka"}_${obligatory[i]}';
                    final saved = p.getInt(key);
                    return ListTile(
                      title: Text((b ? namesBn : namesEn)[i]),
                      subtitle: Text(
                        saved == null
                            ? (b ? 'সময় দিন' : 'Set time')
                            : TimeOfDay(
                              hour: saved ~/ 60,
                              minute: saved % 60,
                            ).format(context),
                      ),
                      trailing:
                          saved == null
                              ? null
                              : IconButton(
                                icon: const Icon(Icons.clear),
                                onPressed: () async {
                                  await p.remove(key);
                                  if (mounted) setState(() {});
                                },
                              ),
                      onTap: () async {
                        final time = await showTimePicker(
                          context: context,
                          initialTime:
                              saved == null
                                  ? TimeOfDay.now()
                                  : TimeOfDay(
                                    hour: saved ~/ 60,
                                    minute: saved % 60,
                                  ),
                        );
                        if (time != null) {
                          await p.setInt(key, time.hour * 60 + time.minute);
                          if (mounted) setState(() {});
                        }
                      },
                    );
                  },
                ),
            ],
          );
        },
      ),
    );
  }
}
