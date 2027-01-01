import '../../../core/services/noor_notification_service.dart';
import '../../../core/services/ramadan_schedule.dart';
import '../../../shared/widgets/noor_season_panel.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/localization/season.dart';
import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/noori_text.dart';
import '../../settings/screens/personal_reminders.dart';
import '../../quran/screens/short_surahs_screen.dart';

class ShawwalCard extends StatefulWidget {
  const ShawwalCard({
    super.key,
    required this.day,
    required this.year,
    required this.lang,
    required this.prefs,
  });
  final int year, day;
  final String lang;
  final SharedPreferences prefs;
  @override
  State<ShawwalCard> createState() => _ShawwalState();
}

class _ShawwalState extends State<ShawwalCard> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final key = 'shawwal_six_${widget.year}';
    final saved = shawwalDays(widget.prefs, widget.year);
    final count = saved.where((n) => n <= widget.day).length;
    final d = AppStrings(widget.lang).digits;
    return NoorSeasonPanel(
      margin: const EdgeInsets.all(12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: NooriText(
                    season(widget.lang, 'Six fasts of Shawwal'),
                    style: TextStyle(
                      color: seasonInk(context),
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                NooriText(
                  '${d(count)} / ${d(6)}',
                  style: TextStyle(
                    color: seasonInk(context),
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              minHeight: 6,
              borderRadius: BorderRadius.circular(8),
              color: seasonInk(context),
              backgroundColor: const Color(0x5576aa94),
              value: (count / 6).clamp(0, 1).toDouble(),
            ),
            const SizedBox(height: 12),
            NooriText(season(widget.lang, 'Select completed days after Eid')),
            Wrap(
              spacing: 6,
              children: [
                for (int i = 2; i <= widget.day; i++)
                  FilterChip(
                    side: seasonLine,
                    shape: seasonPill,
                    selectedColor: noorGold,
                    checkmarkColor: noorEmerald,
                    backgroundColor:
                        Theme.of(context).brightness == Brightness.light
                            ? Colors.white
                            : const Color(0xff0b382e),
                    key: Key('shawwal_$i'),
                    label: NooriText(d(i)),
                    labelStyle: TextStyle(
                      fontFamily: 'Roboto',
                      fontWeight: FontWeight.bold,
                      color:
                          saved.contains(i) ? noorEmerald : seasonInk(context),
                    ),
                    selected: saved.contains(i),
                    onSelected:
                        busy || (!saved.contains(i) && saved.length >= 6)
                            ? null
                            : (on) async {
                              setState(() => busy = true);
                              final next = {...saved};
                              if (on) {
                                next.add(i);
                              } else {
                                next.remove(i);
                              }
                              try {
                                await widget.prefs.setStringList(
                                  key,
                                  next.map((n) => '$n').toList(),
                                );
                                if (widget.prefs.getBool('shawwal_alert') ==
                                    true) {
                                  await NoorNotificationService.instance
                                      .syncFromPreferences(widget.prefs);
                                }
                              } finally {
                                if (mounted) setState(() => busy = false);
                              }
                            },
                  ),
              ],
            ),
            SeasonalSwitch(
              prefs: widget.prefs,
              bn: widget.lang == 'bn',
              shawwal: true,
            ),
            NooriText(
              widget.lang == 'bn' ? 'সহিহ মুসলিম ১১৬৪ক' : 'Sahih Muslim 1164a',
              style: TextStyle(color: seasonInk(context), fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class NightPanel extends StatelessWidget {
  const NightPanel({
    super.key,
    required this.lang,
    required this.night,
    required this.third,
    required this.dawn,
  });
  final int night;
  final String lang, third, dawn;
  @override
  Widget build(BuildContext context) {
    final d = AppStrings(lang).digits;
    void open(Widget page) =>
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => page));
    return Container(
      key: const Key('last_nights'),
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(18),
      decoration: seasonSurface(mosque: true),
      child: DefaultTextStyle(
        style: const TextStyle(
          fontFamily: 'Roboto',
          color: Colors.white,
          fontSize: 15,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: NooriText(
                    season(lang, 'Last ten nights'),
                    style: const TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Color(0xffffdc97),
                    ),
                  ),
                ),
                const Icon(
                  Icons.nights_stay_rounded,
                  color: Color(0xffffdc97),
                  size: 42,
                ),
              ],
            ),
            NooriText(
              '${season(lang, "Night")} ${d(night)}   ·   ${season(lang, "Final third")}',
            ),
            NooriText(
              '$third – $dawn',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 19),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final pair in [
                  ('Personal duas', const PersonalDuas()),
                  ('Quran', const ShortSurahsScreen()),
                ])
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: seasonLine,
                      backgroundColor: const Color(0x99052e21),
                      foregroundColor: noorGold,
                      textStyle: const TextStyle(fontFamily: 'Roboto'),
                    ),
                    onPressed: () => open(pair.$2),
                    child: NooriText(season(lang, pair.$1)),
                  ),
              ],
            ),
            NooriText(
              lang == 'bn'
                  ? 'সূরা আল-কদর ৯৭ • সহিহ বুখারি ২০১৭'
                  : 'Quran 97 · Sahih al-Bukhari 2017',
              style: const TextStyle(color: noorGold, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }
}

class SeasonalSwitch extends StatefulWidget {
  const SeasonalSwitch({
    super.key,
    required this.prefs,
    required this.bn,
    this.shawwal = false,
  });
  final SharedPreferences prefs;
  final bool bn, shawwal;
  @override
  State<SeasonalSwitch> createState() => _SeasonalSwitchState();
}

class _SeasonalSwitchState extends State<SeasonalSwitch> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final p = widget.prefs, bn = widget.bn, shawwal = widget.shawwal;
    final key = shawwal ? 'shawwal_alert' : 'odd_nights';
    final old = p.getBool(key) ?? false;
    return SwitchListTile(
      key: Key(key),
      value: old,
      title: NooriText(
        shawwal
            ? (bn ? 'শাওয়ালের সেহরি' : 'Shawwal suhoor')
            : (bn ? 'বিজোড় রাতের স্মরণিকা' : 'Odd nights'),
      ),
      subtitle: NooriText(
        shawwal
            ? (bn
                ? '২ শাওয়াল থেকে প্রতিদিন ফজরের ৪৫ মিনিট আগে। ৬টি রোজা চিহ্নিত করলে বন্ধ হবে।'
                : 'Daily from 2 Shawwal, 45 min before Fajr. Stops at six logged fasts.')
            : (bn
                ? '২১, ২৩, ২৫, ২৭ ও ২৯তম রাতের শুরুতে মাগরিবের ৩০ মিনিট পর'
                : '30 min after sunset as nights 21, 23, 25, 27 and 29 begin'),
      ),
      onChanged:
          busy
              ? null
              : (v) async {
                setState(() => busy = true);
                final service = NoorNotificationService.instance;
                try {
                  if (v && !await service.requestPermission()) {
                    throw StateError('permission');
                  }
                  await p.setBool(key, v);
                  await service.syncFromPreferences(p);
                } catch (_) {
                  await p.setBool(key, old);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: NooriText(
                          bn
                              ? 'নোটিফিকেশনের অনুমতি ও সেটিংস দেখুন'
                              : 'Check notification permissions and settings',
                        ),
                      ),
                    );
                  }
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
    );
  }
}
