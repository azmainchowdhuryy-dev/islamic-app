import '../../../core/localization/app_strings.dart';
import '../../../core/localization/noori_labels.dart';
import 'dart:async';
import '../../../core/services/companion_schedule.dart';
import '../../../shared/widgets/companion.dart';
import 'personal_reminders.dart';
import '../../quran/screens/short_surahs_screen.dart'
    show KhatamScreen, planTitle;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/localization/bn_digits.dart';
import '../../../core/time/bangladesh_clock.dart';
import '../../../core/time/prayer_clock.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../home/models/home_city.dart';
import '../models/amal_summary.dart';

const _mint = Color(0xFF94E3B9);
const _muted = Color(0xFFD2E8DB);

TextStyle _text(double size, [Color color = noorIvory, bool bold = false]) =>
    TextStyle(
      fontSize: size,
      color: color,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
      height: 1.3,
    );

List<String> _prayerNames(BuildContext context) {
  final strings = AppStrings(Localizations.localeOf(context).languageCode);
  return obligatory.map(strings.t).toList(growable: false);
}

String _label(BuildContext context, String text) =>
    uiLabel(Localizations.localeOf(context).languageCode, text);
String _digits(Object value, bool bn) =>
    localizeDigits(value, bn ? 'bn' : 'en');
String _clock(int value, bool bn) {
  final hour = value ~/ 60, minute = value % 60;
  final time =
      '${hour % 12 == 0 ? 12 : hour % 12}:${minute.toString().padLeft(2, '0')}';
  if (!bn) return '$time ${hour < 12 ? "AM" : "PM"}';
  final period = switch (hour) {
    < 4 => 'রাত',
    < 6 => 'ভোর',
    < 12 => 'সকাল',
    < 15 => 'দুপুর',
    < 18 => 'বিকেল',
    < 19 => 'সন্ধ্যা',
    _ => 'রাত',
  };
  return '$period ${_digits(time, bn)}';
}

class AmalCard extends ConsumerStatefulWidget {
  const AmalCard({required this.prefs, required this.bn, super.key});
  final SharedPreferences prefs;
  final bool bn;

  @override
  ConsumerState<AmalCard> createState() => _AmalCardState();
}

class _AmalCardState extends ConsumerState<AmalCard> {
  @override
  Widget build(BuildContext context) {
    final bn = widget.bn, prefs = widget.prefs;
    final cityId = prefs.getString('home_city') ?? 'dhaka';
    final cities = ref.watch(homeCitiesProvider);
    final city = cities.valueOrNull?.where((c) => c.id == cityId).firstOrNull;
    final now = ref.watch(appClockProvider);
    final data = AmalSummary(
      prefs,
      cityId,
      prayerClock(now(), city?.timeZone),
      1,
    );
    final next = data.next;
    final names = _prayerNames(context);
    final count = _digits('${data.today.length}/5', bn);
    final nextText =
        data.nextGroup == null
            ? (_label(context, 'Set congregation times'))
            : '${data.tomorrow ? "${_label(context, 'Tomorrow')} " : ""}${prayerN(Localizations.localeOf(context).languageCode, data.nextGroup!.$2)} · ${_clock(data.nextGroup!.$1, bn)}';
    return DecoratedBox(
      decoration: noorPanel(radius: 19, selected: true),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('more_amal_dashboard'),
          borderRadius: BorderRadius.circular(19),
          onTap: () async {
            HomeCity? selected = city;
            if (selected == null) {
              try {
                final available = await ref.read(homeCitiesProvider.future);
                selected = available.where((c) => c.id == cityId).firstOrNull;
              } catch (_) {
                if (!mounted) return;
                ref.invalidate(homeCitiesProvider);
              }
            }
            if (!context.mounted) return;
            if (selected == null) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: NooriText(
                    bn
                        ? 'নামাজের লোকেশন বেছে নিন'
                        : 'Select your prayer location',
                  ),
                ),
              );
              return;
            }
            final selectedCity = selected;
            await Navigator.of(context).push<void>(
              MaterialPageRoute(
                builder:
                    (_) => AmalDashboard(
                      prefs: prefs,
                      bn: bn,
                      city: selectedCity,
                      now: now,
                    ),
              ),
            );
            if (mounted) setState(() {});
          },
          child: Padding(
            padding: const EdgeInsets.fromLTRB(15, 14, 15, 11),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: NooriText(
                        _label(context, 'My worship and congregation'),
                        style: _text(20, noorGold, true),
                      ),
                    ),
                    const Icon(Icons.chevron_right_rounded, color: noorGold),
                  ],
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, bounds) {
                    final wide =
                        bounds.maxWidth > 294 &&
                        MediaQuery.textScalerOf(context).scale(14) < 18;
                    return Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Wrap(
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 6,
                                children: [
                                  NooriText(
                                    _label(context, 'Prayers today'),
                                    style: _text(14),
                                  ),
                                  NooriText(
                                    count,
                                    style: _text(20, noorGold, true),
                                  ),
                                  if (bn) NooriText('ওয়াক্ত', style: _text(13)),
                                ],
                              ),
                              const SizedBox(height: 7),
                              Row(
                                children: [
                                  for (var i = 0; i < 5; i++)
                                    Expanded(
                                      child: _mark(
                                        names[i],
                                        data.today.contains(obligatory[i]),
                                        i == next && !data.tomorrow,
                                        bn,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (wide) ...[
                          const SizedBox(width: 8),
                          Image.asset(
                            'assets/images/noor_amal_mat.webp',
                            width: bounds.maxWidth * .37,
                            excludeFromSemantics: true,
                          ),
                        ],
                      ],
                    );
                  },
                ),
                const Divider(height: 23, color: Color(0x59E6CF86)),
                Wrap(
                  spacing: 10,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.mosque_outlined,
                          color: noorGold,
                          size: 18,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: NooriText(
                            _label(context, 'Next congregation'),
                            style: _text(14),
                          ),
                        ),
                      ],
                    ),
                    NooriText(nextText, style: _text(14, noorGold, true)),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mark(String label, bool done, bool upcoming, bool bn) => Semantics(
    label:
        '$label, ${done ? (bn ? "আদায় হয়েছে" : "completed") : (bn ? "চিহ্নিত হয়নি" : "not marked")}',
    excludeSemantics: true,
    child: Column(
      children: [
        Container(
          width: 23,
          height: 23,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? _mint : null,
            border: Border.all(
              color:
                  done
                      ? _mint
                      : upcoming
                      ? noorGold
                      : const Color(0xFF77A893),
            ),
          ),
          child:
              done
                  ? const Icon(Icons.check, size: 16, color: noorEmerald)
                  : upcoming
                  ? const Icon(Icons.access_time, size: 15, color: noorGold)
                  : null,
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: NooriText(
            label,
            style: _text(11.5, upcoming && !done ? noorGold : _muted),
          ),
        ),
      ],
    ),
  );
}

class AmalDashboard extends StatefulWidget {
  const AmalDashboard({
    super.key,
    required this.prefs,
    required this.bn,
    required this.city,
    required this.now,
  });
  final SharedPreferences prefs;
  final bool bn;
  final HomeCity city;
  final DateTime Function() now;
  @override
  State<AmalDashboard> createState() => _AmalDashboardState();
}

class _AmalDashboardState extends State<AmalDashboard> {
  int days = 7;
  late final Timer _timer;
  bool get bn => widget.bn;
  String digits(Object n) => _digits(n, bn);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => setState(() {}),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _edit(int index, int? current) async {
    final key = jamaatKey(activeMosque(widget.prefs, widget.city.id), index);
    final name = _prayerNames(context)[index];
    if (current != null) {
      final change = await showModalBottomSheet<bool>(
        context: context,
        builder:
            (sheet) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(title: NooriText('$name · ${_clock(current, bn)}')),
                  ListTile(
                    leading: const Icon(Icons.edit_outlined),
                    title: NooriText(bn ? 'সময় পরিবর্তন করুন' : 'Change time'),
                    onTap: () => Navigator.pop(sheet, true),
                  ),
                  ListTile(
                    leading: const Icon(Icons.delete_outline),
                    title: NooriText(bn ? 'সময় মুছে দিন' : 'Remove time'),
                    onTap: () => Navigator.pop(sheet, false),
                  ),
                ],
              ),
            ),
      );
      if (change == null || !mounted) return;
      if (!change) {
        await widget.prefs.remove(key);
        unawaited(syncExtrasN(widget.prefs));
        if (mounted) setState(() {});
        return;
      }
    }
    final now = prayerClock(widget.now(), widget.city.timeZone);
    final initial = current ?? now.hour * 60 + now.minute;
    final time = await showTimePicker(
      context: context,
      helpText: bn ? '$name জামাতের সময়' : '$name congregation time',
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    if (time == null) return;
    await widget.prefs.setInt(key, time.hour * 60 + time.minute);
    unawaited(syncExtrasN(widget.prefs));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final now = prayerClock(widget.now(), widget.city.timeZone);
    final summary = AmalSummary(widget.prefs, widget.city.id, now, days);
    return Scaffold(
      backgroundColor: noorEmerald,
      appBar: noorMasthead(
        title: _label(context, 'My worship and congregation'),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(13, 10, 13, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: const Color(0xFF05271F),
                border: Border.all(color: const Color(0xFF39745C)),
                borderRadius: BorderRadius.circular(29),
              ),
              child: Row(
                children: [
                  for (final n in [7, 30])
                    Expanded(
                      child: Semantics(
                        selected: n == days,
                        child: TextButton(
                          key: Key('amal_range_$n'),
                          style: TextButton.styleFrom(
                            backgroundColor:
                                n == days ? noorGold : Colors.transparent,
                            foregroundColor:
                                n == days ? noorEmerald : noorIvory,
                          ),
                          onPressed: () => setState(() => days = n),
                          child: NooriText(
                            bn ? 'গত ${digits(n)} দিন' : 'Last $n days',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _totals(summary),
            const SizedBox(height: 12),
            _chart(now, summary),
            const SizedBox(height: 12),
            ActionN(
              Icons.mosque_outlined,
              mosqueTitle(context),
              () async {
                await openN(context, MyMosques(city: widget.city));
                if (mounted) setState(() {});
              },
              detail: trN(
                context,
                'বাসা, অফিস, জুমা, রিমাইন্ডার ও QR',
                'Home, office, Friday, reminders and QR',
              ),
            ),
            _congregation(summary),
            ActionN(Icons.menu_book, planTitle(context), () async {
              await openN(context, const KhatamScreen());
              if (mounted) setState(() {});
            }, detail: _readerSummary()),
          ],
        ),
      ),
    );
  }

  Widget _totals(AmalSummary summary) {
    final entries = [
      (
        Icons.mosque_outlined,
        bn ? 'নামাজ' : 'Prayers',
        summary.total,
        5 * days,
        bn ? 'ওয়াক্ত' : 'prayers',
      ),
      (
        Icons.menu_book_rounded,
        bn ? 'কুরআন পাঠ' : 'Quran',
        summary.quranDays,
        days,
        bn ? 'দিন' : 'days',
      ),
      (
        Icons.grain_rounded,
        bn ? 'জিকির' : 'Dhikr',
        summary.dhikrDays,
        days,
        bn ? 'দিন' : 'days',
      ),
    ];
    final cards = [
      for (final e in entries)
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          decoration: noorPanel(),
          child: Column(
            children: [
              Icon(e.$1, color: noorGold, size: 25),
              const SizedBox(height: 5),
              NooriText(e.$2, style: _text(14)),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    NooriText(
                      digits('${e.$3}/${e.$4}'),
                      style: _text(20, noorGold, true),
                    ),
                    const SizedBox(width: 4),
                    NooriText(e.$5, style: _text(12)),
                  ],
                ),
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: e.$3 / e.$4,
                  minHeight: 5,
                  color: noorGold,
                  backgroundColor: const Color(0xFF42765E),
                ),
              ),
            ],
          ),
        ),
    ];
    return LayoutBuilder(
      builder: (context, bounds) {
        if (bounds.maxWidth < 295 ||
            MediaQuery.textScalerOf(context).scale(14) > 19) {
          return Column(
            children: [
              for (final card in cards)
                Padding(padding: const EdgeInsets.only(bottom: 6), child: card),
            ],
          );
        }
        return Row(
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: cards[i]),
            ],
          ],
        );
      },
    );
  }

  String _shortDate(DateTime day) {
    const months = [
      'জানুয়ারি',
      'ফেব্রুয়ারি',
      'মার্চ',
      'এপ্রিল',
      'মে',
      'জুন',
      'জুলাই',
      'আগস্ট',
      'সেপ্টেম্বর',
      'অক্টোবর',
      'নভেম্বর',
      'ডিসেম্বর',
    ];
    const en = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${digits(day.day)} ${(bn ? months : en)[day.month - 1]}';
  }

  Widget _chart(DateTime now, AmalSummary summary) {
    final start = prayerDate(now, 1 - days);
    final labels =
        bn
            ? ['সোম', 'মঙ্গল', 'বুধ', 'বৃহস্পতি', 'শুক্র', 'শনি', 'রবি']
            : ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final range = '${_shortDate(start)} – ${_shortDate(now)}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: noorPanel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            runSpacing: 4,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.bar_chart_rounded, color: noorGold),
                  const SizedBox(width: 6),
                  Flexible(
                    child: NooriText(
                      bn ? 'দৈনিক নামাজ' : 'Daily prayers',
                      style: _text(16, noorGold, true),
                    ),
                  ),
                ],
              ),
              NooriText(range, style: _text(12, _muted)),
            ],
          ),
          const SizedBox(height: 15),
          LayoutBuilder(
            builder: (context, bounds) {
              final width =
                  (bounds.maxWidth / 7).clamp(36.0, double.infinity).toDouble();
              return SingleChildScrollView(
                key: ValueKey(days),
                scrollDirection: Axis.horizontal,
                reverse: true,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: List.generate(days, (i) {
                    final date = prayerDate(start, i);
                    final today = i == days - 1;
                    final n = summary.prayers[i];
                    final color = today ? noorGold : _mint;
                    final label =
                        today
                            ? (bn ? 'আজ' : 'Today')
                            : days == 7
                            ? labels[date.weekday - 1]
                            : digits(date.day);
                    final description =
                        '${_shortDate(date)}, ${digits(n)} ${bn ? "ওয়াক্ত" : "prayers"}';
                    return Semantics(
                      label: description,
                      excludeSemantics: true,
                      child: Tooltip(
                        message: description,
                        child: SizedBox(
                          width: width,
                          child: Column(
                            children: [
                              NooriText(
                                digits(n),
                                style: _text(
                                  14,
                                  today ? noorGold : noorIvory,
                                  true,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: 21,
                                height: n == 0 ? 2.0 : 17.0 * n,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      color,
                                      today
                                          ? const Color(0xFFCFAD52)
                                          : const Color(0xFF409D78),
                                    ],
                                  ),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(6),
                                  ),
                                ),
                              ),
                              const Divider(
                                height: 1,
                                color: Color(0x557CB091),
                              ),
                              const SizedBox(height: 7),
                              SizedBox(
                                height: MediaQuery.textScalerOf(
                                  context,
                                ).scale(18),
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: NooriText(
                                    label,
                                    style: _text(
                                      12,
                                      today ? noorGold : _muted,
                                      today,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              );
            },
          ),
          if (days == 30) ...[
            const SizedBox(height: 9),
            NooriText(
              bn
                  ? 'আগের দিনগুলো দেখতে ডানে সোয়াইপ করুন'
                  : 'Swipe right to see earlier days',
              style: _text(12, _muted),
            ),
          ],
        ],
      ),
    );
  }

  String _readerSummary() {
    final key = widget.now().toLocal().toIso8601String().substring(0, 10);
    int n(String type) =>
        widget.prefs.getStringList('quran_${type}_$key')?.length ?? 0;
    final last = widget.prefs.getString('noor_quran_last_location') ?? '·';
    return bn
        ? 'শেষ দেখা $last\nআজ পড়েছি ${digits(n("confirmed"))} আয়াত · শুনেছি ${digits(n("heard"))} আয়াত ও ${digits(n("heard_surah"))} পূর্ণ সূরা'
        : 'Last viewed $last\nToday · ${n("confirmed")} ayahs read · ${n("heard")} ayahs and ${n("heard_surah")} surahs heard';
  }

  Widget _congregation(AmalSummary summary) {
    final city = widget.city.name(bn ? 'bn' : 'en');
    const icons = [
      Icons.wb_twilight,
      Icons.wb_sunny_outlined,
      Icons.wb_cloudy_outlined,
      Icons.wb_twilight_outlined,
      Icons.nightlight_outlined,
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 15, 12, 9),
      decoration: noorPanel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 5,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mosque_outlined, color: noorGold),
                  const SizedBox(width: 7),
                  Flexible(
                    child: NooriText(
                      bn ? 'জামাতের সময়' : 'Congregation times',
                      style: _text(16, noorGold, true),
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.location_on_outlined,
                    color: noorGold,
                    size: 17,
                  ),
                  Flexible(child: NooriText(city, style: _text(13, noorGold))),
                ],
              ),
            ],
          ),
          const SizedBox(height: 4),
          NooriText(
            bn
                ? 'আপনার দেওয়া স্থানীয় মসজিদের সময়'
                : 'Your saved local mosque times',
            style: _text(12, _muted),
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < summary.jamaat.length; i++) ...[
            if (i != summary.next && i - 1 != summary.next)
              const Divider(height: 1, color: Color(0x3871A990)),
            _prayerRow(i, icons[i], summary),
          ],
        ],
      ),
    );
  }

  Widget _prayerRow(int i, IconData icon, AmalSummary summary) {
    final active = i == summary.next;
    final color = active ? noorGold : noorIvory;
    final saved = summary.jamaat[i];
    final label =
        saved == null ? (bn ? 'সময় দিন' : 'Set time') : _clock(saved, bn);
    return Material(
      color: active ? const Color(0x23F7CD66) : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(11),
        side:
            active
                ? const BorderSide(color: Color(0xAAD6B663))
                : BorderSide.none,
      ),
      child: InkWell(
        key: Key('amal_jamaat_${obligatory[i]}'),
        borderRadius: BorderRadius.circular(11),
        onTap: () => _edit(i, saved),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 15),
          child: Row(
            children: [
              Icon(icon, size: 21, color: noorGold),
              const SizedBox(width: 9),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  runSpacing: 5,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    NooriText(
                      _prayerNames(context)[i],
                      style: _text(15, color, true),
                    ),
                    if (active)
                      Container(
                        decoration: BoxDecoration(
                          color: noorGold,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        child: NooriText(
                          summary.tomorrow
                              ? (bn ? 'আগামীকাল' : 'Tomorrow')
                              : (bn ? 'পরবর্তী' : 'Next'),
                          style: _text(11, noorEmerald, true),
                        ),
                      ),
                    NooriText(label, style: _text(15, color)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Icon(
                saved == null ? Icons.add : Icons.edit_outlined,
                size: 17,
                color: _muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
