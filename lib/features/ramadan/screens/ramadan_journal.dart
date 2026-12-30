import 'zakat_assets.dart';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:share_plus/share_plus.dart';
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
  int duaCount(List<String> log) =>
      int.tryParse(
        (log.where((k) => k.startsWith('dua:')).firstOrNull ?? 'dua:0')
            .substring(4),
      ) ??
      0;
  Future<void> save(Set<String> next) async {
    setState(() => saving = true);
    try {
      await widget.prefs.setStringList(key(index), next.toList());
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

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
    final logs = List.generate(widget.days, read);
    int groups(List<String> log) =>
        obligatory.where((k) => log.contains('group_$k')).length;
    final jamaatTotal = logs.fold<int>(0, (sum, log) => sum + groups(log));
    var prayerTotal = 0;
    for (int i = 0; i < widget.days; i++) {
      final id = key(i).split('_').last;
      final prayers = widget.prefs.getStringList('prayer_tracker_$id') ?? [];
      prayerTotal +=
          obligatory
              .where((k) => prayers.contains(k) || logs[i].contains('group_$k'))
              .length;
    }
    final duas = logs.fold<int>(0, (sum, log) => sum + duaCount(log));
    final rows = [
      (
        bn ? 'নামাজ' : season(widget.lang, 'Prayers'),
        prayerTotal,
        widget.days * 5,
      ),
      (bn ? 'জামাতে নামাজ' : 'In congregation', jamaatTotal, widget.days * 5),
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
        (e.value, logs.where((a) => a.contains(e.key)).length, widget.days),
    ];
    final today = duaCount(logs[index]);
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
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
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
                NooriText(
                  '${bn ? "দোয়ার সংখ্যা" : "Duas"}   ${n(duas)}',
                  style: const TextStyle(
                    color: noorGold,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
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
                              await save(next);
                            },
                  ),
                const Divider(),
                NooriText(bn ? 'জামাতে পড়া নামাজ' : 'Prayers in congregation'),
                Wrap(
                  spacing: 6,
                  children: [
                    for (int i = 0; i < 5; i++)
                      FilterChip(
                        key: Key('group_${obligatory[i]}'),
                        side: seasonLine,
                        shape: seasonPill,
                        selected: logs[index].contains(
                          'group_${obligatory[i]}',
                        ),
                        label: NooriText((bn ? namesBn : namesEn)[i]),
                        onSelected:
                            saving
                                ? null
                                : (on) {
                                  final next = logs[index].toSet(),
                                      tag = 'group_${obligatory[i]}';
                                  if (on) {
                                    next.add(tag);
                                  } else {
                                    next.remove(tag);
                                  }
                                  save(next);
                                },
                      ),
                  ],
                ),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    NooriText(bn ? 'দোয়া' : 'Duas'),
                    for (final delta in [-1, 0, 1])
                      if (delta == 0)
                        NooriText(n(today))
                      else
                        IconButton(
                          key: Key('dua_$delta'),
                          icon: Icon(
                            delta < 0
                                ? Icons.remove_circle_outline
                                : Icons.add_circle_outline,
                          ),
                          tooltip:
                              delta < 0
                                  ? (bn ? 'কমান' : 'Subtract')
                                  : (bn ? 'বাড়ান' : 'Add'),
                          onPressed:
                              saving || today + delta < 0
                                  ? null
                                  : () {
                                    final next =
                                        logs[index]
                                            .where((k) => !k.startsWith('dua:'))
                                            .toSet();
                                    if (today + delta > 0) {
                                      next.add('dua:${today + delta}');
                                    }
                                    save(next);
                                  },
                        ),
                  ],
                ),
              ],
            ),
          ),
          OutlinedButton.icon(
            key: const Key('summary_preview'),
            icon: const Icon(Icons.ios_share),
            label: NooriText(
              bn ? 'রিপোর্ট কার্ড তৈরি করুন' : 'Create summary card',
            ),
            onPressed:
                () => showSummary(
                  context,
                  bn,
                  '${n(widget.days)} ${bn ? "দিন" : "days"}',
                  {
                    for (final row in rows)
                      row.$1: '${n(row.$2)} / ${n(row.$3)}',
                    bn ? 'দোয়ার সংখ্যা' : 'Duas': n(duas),
                  },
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
  bool detailed = false;
  double? net;
  @override
  Widget build(BuildContext context) {
    final lang =
        widget.bn ? "bn" : Localizations.localeOf(context).languageCode;
    final bn = widget.bn,
        value = estimateZakat(
          detailed ? [net?.toString() ?? '', fields[1], fields[2]] : fields,
        );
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
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NoorSeasonPanel(
              featured: true,
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.calculate_outlined,
                    color: noorGold,
                    size: 30,
                  ),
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
            SwitchListTile(
              key: const Key('asset_mode'),
              value: detailed,
              title: NooriText(bn ? 'সম্পদভিত্তিক হিসাব' : 'Itemize assets'),
              onChanged:
                  (v) => setState(() {
                    detailed = v;
                    net = null;
                  }),
            ),
            if (detailed)
              AssetBreakdown(bn: bn, onNet: (v) => setState(() => net = v)),
            for (int i = detailed ? 1 : 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.only(top: 18),
                key: ValueKey('estimate_$i'),
                child: TextFormField(
                  initialValue: fields[i],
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
                      borderSide: BorderSide(
                        color: seasonInk(context),
                        width: 2,
                      ),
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
                value == null && detailed
                    ? (bn
                        ? 'সম্পদের পরিমাণ, স্বর্ণের দর (প্রযোজ্য হলে), নিসাব ও হার যাচাই করুন।'
                        : 'Check assets, applicable gold price, threshold and rate.')
                    : value == null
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
      ),
    );
  }
}

Future<void> showSummary(
  BuildContext context,
  bool bn,
  String period,
  Map<String, String> rows,
) async {
  final selected = <String>{};
  final preview = GlobalKey();
  var busy = false;
  await showDialog<void>(
    context: context,
    builder:
        (ctx) => StatefulBuilder(
          builder:
              (ctx, change) => AlertDialog(
                title: NooriText(
                  bn ? 'যা শেয়ার করতে চান বাছুন' : 'Choose what to share',
                ),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Wrap(
                        spacing: 5,
                        children: [
                          for (final label in rows.keys)
                            FilterChip(
                              label: NooriText(label),
                              selected: selected.contains(label),
                              side: seasonLine,
                              onSelected:
                                  busy
                                      ? null
                                      : (on) => change(() {
                                        if (on) {
                                          selected.add(label);
                                        } else {
                                          selected.remove(label);
                                        }
                                      }),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      RepaintBoundary(
                        key: preview,
                        child: Container(
                          width: 320,
                          color: noorEmerald,
                          padding: const EdgeInsets.all(8),
                          child: Container(
                            decoration: seasonSurface(mosque: true),
                            padding: const EdgeInsets.all(16),
                            child: DefaultTextStyle(
                              style: const TextStyle(
                                color: noorIvory,
                                fontSize: 15,
                                fontFamily: 'Roboto',
                              ),
                              child: Column(
                                children: [
                                  const Icon(
                                    Icons.nights_stay_outlined,
                                    color: noorGold,
                                    size: 32,
                                  ),
                                  NooriText(
                                    bn ? 'আমার রমজান' : 'My Ramadan',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: noorGold,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20,
                                    ),
                                  ),
                                  NooriText(period),
                                  for (final row in rows.entries)
                                    if (selected.contains(row.key)) ...[
                                      const Divider(color: Color(0x66ffda81)),
                                      Wrap(
                                        alignment: WrapAlignment.center,
                                        spacing: 12,
                                        children: [
                                          NooriText(row.key),
                                          NooriText(
                                            row.value,
                                            style: const TextStyle(
                                              color: noorGold,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  const SizedBox(height: 14),
                                  const Text(
                                    'N O O R I',
                                    style: TextStyle(color: noorGold),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: busy ? null : () => Navigator.pop(ctx),
                    child: NooriText(bn ? 'বন্ধ' : 'Close'),
                  ),
                  FilledButton(
                    key: const Key('share_summary'),
                    onPressed:
                        busy || selected.isEmpty
                            ? null
                            : () async {
                              change(() => busy = true);
                              try {
                                await WidgetsBinding.instance.endOfFrame;
                                if (!ctx.mounted) return;
                                final boundary =
                                    preview.currentContext!.findRenderObject()
                                        as RenderRepaintBoundary;
                                final image = await boundary.toImage(
                                  pixelRatio: 3,
                                );
                                try {
                                  final png = await image.toByteData(
                                    format: ui.ImageByteFormat.png,
                                  );
                                  await SharePlus.instance.share(
                                    ShareParams(
                                      files: [
                                        XFile.fromData(
                                          png!.buffer.asUint8List(),
                                          mimeType: 'image/png',
                                        ),
                                      ],
                                      fileNameOverrides: ['Noori-Ramadan.png'],
                                    ),
                                  );
                                } finally {
                                  image.dispose();
                                }
                              } catch (_) {
                                if (ctx.mounted) {
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: NooriText(
                                        bn
                                            ? 'শেয়ার করা যায়নি'
                                            : 'Could not share card',
                                      ),
                                    ),
                                  );
                                }
                              } finally {
                                if (ctx.mounted) change(() => busy = false);
                              }
                            },
                    child: NooriText(bn ? 'শেয়ার' : 'Share'),
                  ),
                ],
              ),
        ),
  );
}
