import '../../../shared/widgets/noor_season_panel.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../../core/localization/season.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../shared/widgets/noori_text.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/companion_schedule.dart';
import '../../../core/time/prayer_clock.dart';
import '../../settings/models/amal_summary.dart';
import '../../quran/screens/short_surahs_screen.dart' show KhatamScreen;

class RamadanJournal extends StatefulWidget {
  const RamadanJournal({
    super.key,
    required this.prefs,
    required this.first,
    required this.days,
    required this.lang,
    required this.city,
    required this.finished,
  });
  final SharedPreferences prefs;
  final DateTime first;
  final String lang, city;
  final int days;
  final bool finished;
  @override
  State<RamadanJournal> createState() => _JournalState();
}

class _JournalState extends State<RamadanJournal> {
  late int index = widget.days - 1;
  bool saving = false;
  String key(int i) =>
      'ramadan_private_${prayerDate(widget.first, i).toIso8601String().substring(0, 10)}';
  List<String> read(int i) => widget.prefs.getStringList(key(i)) ?? [];
  @override
  Widget build(BuildContext context) {
    final bn = widget.lang == 'bn', s = AppStrings(widget.lang);
    final summary = AmalSummary(
      widget.prefs,
      widget.city,
      prayerDate(widget.first, widget.days - 1),
      widget.days,
    );
    final items = {
      'fast': bn ? 'রোজা' : season(widget.lang, 'Fast'),
      'tara': bn ? 'তারাবিহ' : season(widget.lang, 'Tarawih'),
      'night': bn ? 'তাহাজ্জুদ' : season(widget.lang, 'Tahajjud'),
    };
    final date = prayerDate(widget.first, index);
    final n = s.digits;
    return Scaffold(
      backgroundColor:
          Theme.of(context).brightness == Brightness.dark ? noorEmerald : null,
      appBar: noorMasthead(
        title: bn ? 'আমার রমজান' : season(widget.lang, 'My Ramadan'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          NoorSeasonPanel(
            featured: true,
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NooriText(
                  bn
                      ? '${n(widget.days)} দিনের হিসাব'
                      : '${n(widget.days)} ${season(widget.lang, "days")}',
                  style: const TextStyle(
                    color: Color(0xffffdb91),
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(color: Color(0x66ffda81), height: 20),
                for (final row in [
                  (
                    bn ? 'নামাজ' : season(widget.lang, 'Prayers'),
                    summary.total,
                    widget.days * 5,
                  ),
                  (
                    bn ? 'কুরআন পাঠ' : season(widget.lang, 'Quran reading'),
                    summary.quranDays,
                    widget.days,
                  ),
                  (
                    bn ? 'যিকির' : season(widget.lang, 'Dhikr'),
                    summary.dhikrDays,
                    widget.days,
                  ),
                  for (final e in items.entries)
                    (
                      e.value,
                      List.generate(
                        widget.days,
                        read,
                      ).where((a) => a.contains(e.key)).length,
                      widget.days,
                    ),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: NooriText(
                            row.$1,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        NooriText(
                          '${n(row.$2)} / ${n(row.$3)}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          UiCaption(
            bn
                ? 'শুধু আপনার সংরক্ষিত তথ্য দেখানো হচ্ছে। কোনো ঘর ফাঁকা থাকলে ধরে নেওয়া হবে না যে আপনি আমল করেননি।'
                : season(widget.lang, 'Saved entries only'),
          ),
          NoorSeasonPanel(
            margin: const EdgeInsets.symmetric(vertical: 14),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed:
                          index > 0 && !saving
                              ? () => setState(() => index--)
                              : null,
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: NooriText(
                        bn
                            ? '${n(index + 1)} রমজান  ·  ${n(date.day)}/${n(date.month)}'
                            : '${season(widget.lang, "Ramadan")} ${index + 1}  ·  ${date.day}/${date.month}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      onPressed:
                          index + 1 < widget.days && !saving
                              ? () => setState(() => index++)
                              : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const Divider(height: 1, color: Color(0x77cba96c)),
                for (final e in items.entries)
                  CheckboxListTile(
                    activeColor: seasonInk(context),
                    checkColor:
                        Theme.of(context).brightness == Brightness.dark
                            ? noorEmerald
                            : noorIvory,
                    title: NooriText(e.value),
                    value: read(index).contains(e.key),
                    onChanged:
                        saving
                            ? null
                            : (v) async {
                              final next = read(index).toSet();
                              if (v == true) {
                                next.add(e.key);
                              } else {
                                next.remove(e.key);
                              }
                              setState(() => saving = true);
                              try {
                                await widget.prefs.setStringList(
                                  key(index),
                                  next.toList(),
                                );
                              } finally {
                                if (mounted) setState(() => saving = false);
                              }
                            },
                  ),
              ],
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xff10543d),
              foregroundColor: noorGold,
              side: seasonLine,
              minimumSize: const Size(0, 48),
              shape: seasonPill,
              textStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 15),
            ),
            onPressed:
                () => Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const KhatamScreen())),
            icon: const Icon(Icons.menu_book),
            label: UiCaption(
              bn
                  ? (widget.finished
                      ? 'শাওয়ালেও পড়া চালিয়ে যান'
                      : 'খতমের পরিকল্পনা')
                  : season(widget.lang, 'Continue reading'),
            ),
          ),
        ],
      ),
    );
  }
}

double? estimateZakat(List<String> inputs) {
  final values =
      inputs.map((v) => double.tryParse(numericInput(v.trim()))).toList();
  if (values.length != 3 ||
      values.any((v) => v == null || !v.isFinite || v < 0)) {
    return null;
  }
  final net = values[0]!, threshold = values[1]!, rate = values[2]!;
  if (threshold <= 0 || rate <= 0 || rate > 100 || net >= 1e15) return null;
  return net < threshold ? 0 : net * rate / 100;
}

class ZakatEstimate extends StatefulWidget {
  const ZakatEstimate(this.bn, {super.key});
  final bool bn;
  @override
  State<ZakatEstimate> createState() => _EstimateState();
}

class _EstimateState extends State<ZakatEstimate> {
  final fields = ['', '', ''];
  @override
  Widget build(BuildContext context) {
    final lang =
        widget.bn ? "bn" : Localizations.localeOf(context).languageCode;
    final bn = widget.bn, value = estimateZakat(fields);
    final labels =
        bn
            ? ['যাকাতযোগ্য নিট সম্পদ', 'নিসাবের মূল্য', 'প্রযোজ্য হার (%)']
            : [
              season(lang, 'Eligible net assets'),
              season(lang, 'Nisab value'),
              season(lang, 'Applicable rate (%)'),
            ];
    return Scaffold(
      backgroundColor:
          Theme.of(context).brightness == Brightness.dark ? noorEmerald : null,
      appBar: noorMasthead(
        title: bn ? 'যাকাতের আনুমানিক হিসাব' : season(lang, 'Zakat estimate'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          NoorSeasonPanel(
            featured: true,
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.calculate_outlined, color: noorGold, size: 30),
                const SizedBox(height: 10),
                UiCaption(
                  bn
                      ? 'একই মুদ্রায় পরিমাণ লিখুন। সম্পদের ধরন, সময়কাল, নিসাব ও হার আলেমের সঙ্গে মিলিয়ে নিন। এটি শুধু আপনার দেওয়া সংখ্যার হিসাব।'
                      : season(
                        lang,
                        'Use one currency. Confirm nisab and rate with a scholar.',
                      ),
                ),
              ],
            ),
          ),
          for (int i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: TextField(
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  filled: true,
                  fillColor:
                      Theme.of(context).brightness == Brightness.dark
                          ? const Color(0xff0b3c30)
                          : const Color(0xfffffdf6),
                  prefixIcon: Icon(
                    [
                      Icons.account_balance_wallet_outlined,
                      Icons.balance,
                      Icons.percent,
                    ][i],
                    color: seasonInk(context),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: seasonLine,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(color: seasonInk(context), width: 2),
                  ),
                  labelText: labels[i],
                ),
                onChanged: (v) => setState(() => fields[i] = v),
              ),
            ),
          const SizedBox(height: 24),
          NoorSeasonPanel(
            padding: const EdgeInsets.all(18),
            child: NooriText(
              value == null
                  ? (bn
                      ? 'তিনটি ঘরেই সঠিক সংখ্যা লিখুন'
                      : season(lang, 'Enter three valid amounts'))
                  : (bn
                          ? 'আনুমানিক পরিমাণ  '
                          : season(lang, 'Estimate') + '  ') +
                      AppStrings(
                        bn ? 'bn' : 'en',
                      ).digits(value.toStringAsFixed(2)),
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: value == null ? 16 : 22,
                color: seasonInk(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
