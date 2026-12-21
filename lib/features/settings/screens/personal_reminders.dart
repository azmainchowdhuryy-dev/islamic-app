import 'dart:async';
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr/qr.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/companion_schedule.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/time/prayer_clock.dart';
import '../../../shared/widgets/companion.dart';
import '../../../shared/widgets/noori_text.dart';
import '../../home/models/home_city.dart';

String mosqueTitle(BuildContext c) =>
    trN(c, 'আমার মসজিদ', 'My mosque', 'मेरी मस्जिद', 'میری مسجد', 'مسجدي');
String duaTitle(BuildContext c) =>
    trN(c, 'আমার দোয়া', 'Personal duas', 'मेरी दुआएँ', 'میری دعائیں', 'أدعيتي');
String calendarTitle(BuildContext c) => trN(
  c,
  'ইসলামিক ক্যালেন্ডার',
  'Islamic calendar',
  'इस्लामी कैलेंडर',
  'اسلامی تقویم',
  'التقويم الهجري',
);

Future<void> syncExtrasN(SharedPreferences p, {BuildContext? c}) async {
  try {
    await NoorNotificationService.instance.syncFromPreferences(p);
  } catch (_) {
    if (c != null && c.mounted)
      messageN(
        c,
        trN(
          c,
          'সময় সেভ হয়েছে। রিমাইন্ডার হালনাগাদ হয়নি।',
          'Saved. Reminder sync failed.',
        ),
      );
  }
}

Future<bool> _allowed(BuildContext c) async {
  try {
    if (await NoorNotificationService.instance.requestPermission()) return true;
  } catch (_) {}
  if (c.mounted)
    messageN(c, trN(c, 'নোটিফিকেশনের অনুমতি দিন', 'Allow notifications first'));
  return false;
}

Future<HomeCity> _city(SharedPreferences p) async {
  final cities = (await loadPrayerCountries()).expand(
    (country) => country.cities,
  );
  return cities.firstWhere(
    (city) => city.id == (p.getString('home_city') ?? 'dhaka'),
    orElse: () => cities.firstWhere((city) => city.id == 'dhaka'),
  );
}

Future<int?> _clock(BuildContext c, int? current) async {
  final chosen = await showTimePicker(
    context: c,
    initialTime:
        current == null
            ? TimeOfDay.now()
            : TimeOfDay(hour: current ~/ 60, minute: current % 60),
  );
  return chosen == null ? null : chosen.hour * 60 + chosen.minute;
}

class PersonalDuas extends StatefulWidget {
  const PersonalDuas({super.key});
  @override
  State<PersonalDuas> createState() => _PersonalDuasState();
}

class _PersonalDuasState extends State<PersonalDuas> {
  SharedPreferences? prefs;
  List<PersonalPrayer> entries = [];
  String zone = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final city = await _city(p);
    if (mounted)
      setState(() {
        prefs = p;
        entries = PersonalPrayer.read(p);
        zone = city.timeZone ?? 'Asia/Dhaka';
      });
  }

  Future<void> save(PersonalPrayer? entry, String id) async {
    final list = [
      for (final row in entries)
        if (row.id != id) row,
      if (entry != null) entry,
    ];
    if (await prefs!.setStringList(
          PersonalPrayer.key,
          list.map((v) => v.encode()).toList(),
        ) &&
        mounted) {
      setState(() => entries = list);
      await syncExtrasN(prefs!, c: context);
    }
  }

  Future<void> write([PersonalPrayer? d]) async {
    final text = await askN(
      context,
      duaTitle(context),
      value: d?.body ?? '',
      limit: 3000,
      lines: 6,
    );
    if (text == null || !mounted) return;
    final id = d?.id ?? DateTime.now().microsecondsSinceEpoch.toString();
    await save(PersonalPrayer(id, text, d?.minute), id);
  }

  Future<void> remind(PersonalPrayer d) async {
    if (d.minute == null) {
      final existing = entries.map((e) => e.minute).whereType<int>().toSet();
      if (existing.length >= 50) {
        messageN(
          context,
          trN(context, '৫০টি রিমাইন্ডারের সীমা', 'Limit of 50 reminder times'),
        );
        return;
      }
    }
    final minute = await _clock(context, d.minute);
    if (minute == null || !mounted || !await _allowed(context) || !mounted)
      return;
    await save(PersonalPrayer(d.id, d.body, minute), d.id);
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: NooriText(duaTitle(c))),
    body:
        prefs == null
            ? const Center(child: CircularProgressIndicator())
            : ListView(
              padding: const EdgeInsets.all(14),
              children: [
                NooriText(
                  trN(
                    c,
                    'শুধু এই ফোনে থাকে। ব্যাকআপে বা নোটিফিকেশনে দোয়ার লেখা যাবে না। প্রতিদিনের সময় · $zone',
                    'Stored on this phone only. Backups and notifications exclude the text. Daily reminders · $zone',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => write(),
                  icon: const Icon(Icons.add),
                  label: NooriText(trN(c, 'দোয়া লিখুন', 'Write a dua')),
                ),
                for (final d in entries.reversed)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SelectableText(d.body),
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: () => remind(d),
                                icon: const Icon(Icons.notifications_outlined),
                                label: NooriText(
                                  d.minute == null
                                      ? trN(c, 'রিমাইন্ডার', 'Reminder')
                                      : wallTime(d.minute!),
                                ),
                              ),
                              if (d.minute != null)
                                IconButton(
                                  tooltip: trN(
                                    c,
                                    'রিমাইন্ডার বন্ধ',
                                    'Turn off reminder',
                                  ),
                                  icon: const Icon(
                                    Icons.notifications_off_outlined,
                                  ),
                                  onPressed:
                                      () => save(
                                        PersonalPrayer(d.id, d.body, null),
                                        d.id,
                                      ),
                                ),
                              IconButton(
                                tooltip: trN(c, 'সম্পাদনা', 'Edit'),
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => write(d),
                              ),
                              IconButton(
                                tooltip: trN(c, 'মুছুন', 'Delete'),
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  if (await confirmN(
                                    c,
                                    trN(c, 'দোয়া মুছবেন?', 'Delete this dua?'),
                                    d.body,
                                  ))
                                    await save(null, d.id);
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
  );
}

class IslamicDays extends StatefulWidget {
  const IslamicDays({super.key});
  @override
  State<IslamicDays> createState() => _IslamicDaysState();
}

class _IslamicDaysState extends State<IslamicDays> {
  SharedPreferences? prefs;
  DateTime? today;
  String zone = '';
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final city = await _city(p);
    if (mounted)
      setState(() {
        prefs = p;
        today = prayerClock(DateTime.now(), city.timeZone);
        zone = city.timeZone ?? 'Asia/Dhaka';
      });
  }

  Future<void> toggle(String key, bool value) async {
    if (value && !await _allowed(context)) return;
    await prefs!.setBool(key, value);
    if (!mounted) return;
    setState(() {});
    await syncExtrasN(prefs!, c: context);
  }

  @override
  Widget build(BuildContext c) {
    final p = prefs;
    final lang = Localizations.localeOf(c).languageCode;
    final items = <IslamicEvent>[];
    if (p != null)
      for (int i = 0; i < 355; i++) {
        final row = islamicEvent(
          prayerDate(today!, i),
          p.getInt('hijri_offset') ?? 0,
          lang,
        );
        if (row.title != null || (row.fast && i < 30)) items.add(row);
      }
    return Scaffold(
      appBar: AppBar(title: NooriText(calendarTitle(c))),
      body:
          p == null
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                padding: const EdgeInsets.all(14),
                children: [
                  NooriText(
                    trN(
                      c,
                      'সম্ভাব্য তারিখ। স্থানীয় চাঁদ দেখার ঘোষণা মিলিয়ে নিন। আগের রাত ৮টায় মনে করানো হবে।',
                      'Estimated dates. Confirm local moon sighting. Reminders at 20:00 the previous evening.',
                    ),
                  ),
                  NooriText(zone),
                  SwitchListTile(
                    title: NooriText(
                      trN(
                        c,
                        'গুরুত্বপূর্ণ দিনের রিমাইন্ডার',
                        'Important dates',
                      ),
                    ),
                    value: p.getBool('alert_calendar') ?? false,
                    onChanged: (v) => toggle('alert_calendar', v),
                  ),
                  SwitchListTile(
                    title: NooriText(
                      trN(
                        c,
                        'সোম ও বৃহস্পতিবারের ঐচ্ছিক রোজা',
                        'Optional Monday and Thursday fasts',
                      ),
                    ),
                    subtitle: const NooriText('Jamiʿ at-Tirmidhi 747'),
                    value: p.getBool('alert_fasts') ?? false,
                    onChanged: (v) => toggle('alert_fasts', v),
                  ),
                  NooriText(
                    trN(
                      c,
                      'আগামী বছরের উল্লেখযোগ্য দিন ও আগামী ৩০ দিনের ঐচ্ছিক রোজা',
                      'Important dates over the next year and optional fasts for 30 days',
                    ),
                  ),
                  for (final row in items)
                    Card(
                      child: ListTile(
                        leading: Icon(
                          row.title == null
                              ? Icons.nights_stay_outlined
                              : Icons.calendar_month,
                        ),
                        title: NooriText(
                          row.title ?? trN(c, 'ঐচ্ছিক রোজা', 'Optional fast'),
                        ),
                        subtitle: NooriText(
                          '${MaterialLocalizations.of(c).formatFullDate(row.date)} · ${trN(c, "হিজরি", "Hijri")} ${row.day}/${row.month}',
                        ),
                      ),
                    ),
                ],
              ),
    );
  }
}

class MyMosques extends StatefulWidget {
  const MyMosques({super.key, this.city});
  final HomeCity? city;
  @override
  State<MyMosques> createState() => _MosquesState();
}

class _MosquesState extends State<MyMosques> {
  SharedPreferences? prefs;
  late HomeCity city;
  String get id => city.id;
  SharedPreferences get p => prefs!;
  String get scope => activeMosque(p, id);
  MosqueTimes get times => MosqueTimes.load(p, id);
  String get lang => Localizations.localeOf(context).languageCode;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final pref = await SharedPreferences.getInstance();
    city = widget.city ?? await _city(pref);
    if (mounted) setState(() => prefs = pref);
  }

  Future<void> update(Future<dynamic> job) async {
    await job;
    if (!mounted) return;
    setState(() {});
    await syncExtrasN(p, c: context);
  }

  Future<void> friday([int? old]) async {
    final value = await _clock(context, old);
    if (value == null) return;
    final saved = times.friday..remove(old);
    if (!saved.contains(value)) saved.add(value);
    saved.sort();
    await update(
      p.setStringList('jamaat_friday_$scope', saved.map((n) => '$n').toList()),
    );
  }

  Future<void> importTimes() async {
    final raw = await askN(
      context,
      trN(
        context,
        'স্ক্যান করা কোড পেস্ট করুন',
        'Paste the code from your QR scanner',
      ),
      limit: 800,
      lines: 4,
    );
    if (raw == null || !mounted) return;
    try {
      final data = MosqueTimes.decode(raw, id, DateTime.now());
      final details = [
        city.name(lang),
        for (int i = 0; i < 5; i++)
          '${prayerN(lang, prayersN[i])} · ${data.daily[i] == null ? "–" : wallTime(data.daily[i]!)}',
        '${jumuahLabel(lang)} · ${data.friday.map(wallTime).join(", ")}',
        trN(
          context,
          'প্রেরকের পরিচয় যাচাই করা হয়নি। মসজিদের সঙ্গে মিলিয়ে নিন। চলতি তালিকা বদলে যাবে।',
          'Sender not authenticated. Verify with the mosque. Replaces the selected timetable.',
        ),
      ].join('\n');
      if (await confirmN(
        context,
        trN(context, 'সূচি বদলাবেন?', 'Replace timetable?'),
        details,
      ))
        await update(data.save(p));
    } on FormatException {
      if (mounted)
        messageN(
          context,
          trN(
            context,
            'ভুল কোড, আলাদা শহর বা সাত দিন পেরিয়ে গেছে।',
            'Invalid code, another city or older than seven days.',
          ),
        );
    }
  }

  Future<void> showCode() async {
    final snapshot = times;
    if (!await confirmN(
          context,
          trN(context, 'সময় মিলিয়ে নিয়েছেন?', 'Confirmed the times?'),
          trN(
            context,
            'শুধু শহর, সময়সূচি ও তৈরি করার তারিখ শেয়ার হবে। কোডটি সাত দিন চলবে।',
            'Only city, times and creation date are shared. Valid for seven days.',
          ),
        ) ||
        !mounted)
      return;
    final payload = snapshot.encode(DateTime.now());
    final qr = _PaintCode(payload);
    await showDialog<void>(
      context: context,
      builder:
          (d) => AlertDialog(
            title: NooriText(city.name(lang)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AspectRatio(aspectRatio: 1, child: CustomPaint(painter: qr)),
                  NooriText(
                    trN(
                      d,
                      'ফোনের ক্যামেরায় স্ক্যান করে কোড কপি করুন। নূরীতে আমার মসজিদ থেকে পেস্ট করুন।',
                      'Scan with the phone camera, copy the code and paste under My mosque.',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: payload));
                  if (d.mounted) Navigator.pop(d);
                },
                child: NooriText(trN(d, 'কপি', 'Copy')),
              ),
              FilledButton.icon(
                onPressed: () async {
                  final data = await qr.png();
                  await SharePlus.instance.share(
                    ShareParams(
                      files: [XFile.fromData(data, mimeType: 'image/png')],
                      fileNameOverrides: ['Noori-times.png'],
                    ),
                  );
                },
                icon: const Icon(Icons.share_outlined),
                label: const NooriText('QR'),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext c) {
    if (prefs == null)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final office = p.getBool('jamaat_office_$id') ?? false;
    final walk = p.getInt('jamaat_walk_$scope') ?? 7;
    final data = times;
    return Scaffold(
      appBar: AppBar(title: NooriText(mosqueTitle(c))),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          NooriText('${city.name(lang)} · ${city.timeZone ?? "Asia/Dhaka"}'),
          Wrap(
            spacing: 10,
            children: [
              for (final work in [false, true])
                ChoiceChip(
                  label: NooriText(
                    work ? trN(c, 'অফিস', 'Office') : trN(c, 'বাসা', 'Home'),
                  ),
                  selected: work == office,
                  onSelected:
                      (_) => update(p.setBool('jamaat_office_$id', work)),
                ),
            ],
          ),
          NooriText(
            trN(
              c,
              'শুধু নির্বাচিত মসজিদের সময় ব্যবহার হবে। ওয়াক্ত বদলালে জামাতের সময় মিলিয়ে নিন।',
              'Only the selected profile is active. Check times when schedules change.',
            ),
          ),
          for (int i = 0; i < 5; i++)
            ListTile(
              title: NooriText(prayerN(lang, prayersN[i])),
              subtitle: NooriText(
                data.daily[i] == null
                    ? trN(c, 'সময় দিন', 'Set time')
                    : wallTime(data.daily[i]!),
              ),
              onTap: () async {
                final value = await _clock(c, data.daily[i]);
                if (value != null)
                  await update(
                    p.setInt('jamaat_${scope}_${prayersN[i]}', value),
                  );
              },
              trailing:
                  data.daily[i] == null
                      ? const Icon(Icons.add_alarm)
                      : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed:
                            () => update(
                              p.remove('jamaat_${scope}_${prayersN[i]}'),
                            ),
                      ),
            ),
          const Divider(),
          ListTile(
            title: NooriText(jumuahLabel(lang)),
            subtitle: NooriText(
              trN(
                c,
                'শুক্রবার যোহরের পরিবর্তে ব্যবহার হবে',
                'Replaces Dhuhr on Fridays',
              ),
            ),
            trailing: IconButton(
              icon: const Icon(Icons.add),
              onPressed: data.friday.length >= 6 ? null : () => friday(),
            ),
          ),
          for (final time in data.friday)
            ListTile(
              title: NooriText(wallTime(time)),
              onTap: () => friday(time),
              trailing: IconButton(
                icon: const Icon(Icons.clear),
                onPressed:
                    () => update(
                      p.setStringList('jamaat_friday_$scope', [
                        for (final n in data.friday)
                          if (n != time) '$n',
                      ]),
                    ),
              ),
            ),
          ListTile(
            title: NooriText(
              trN(c, 'পথের সময় (মিনিট)', 'Travel time (minutes)'),
            ),
            trailing: NooriText('$walk'),
            onTap: () async {
              final v = await askN(
                c,
                trN(c, 'কত মিনিট (১–১২০)?', 'Minutes (1–120)'),
                value: '$walk',
                numeric: true,
                limit: 3,
              );
              if (v == null) return;
              final n = int.tryParse(
                v.replaceAllMapped(
                  RegExp('[০-৯]'),
                  (m) => '${"০১২৩৪৫৬৭৮৯".indexOf(m[0]!)}',
                ),
              );
              if (n == null || n < 1 || n > 120) {
                if (c.mounted) messageN(c, '1–120');
                return;
              }
              await update(p.setInt('jamaat_walk_$scope', n));
            },
          ),
          SwitchListTile(
            title: NooriText(
              trN(c, 'বের হওয়ার রিমাইন্ডার', 'Time to leave reminder'),
            ),
            value: p.getBool('jamaat_alert_$scope') ?? false,
            onChanged: (v) async {
              if (v && !await _allowed(c)) return;
              await update(p.setBool('jamaat_alert_$scope', v));
            },
          ),
          SwitchListTile(
            title: NooriText(
              trN(
                c,
                'বড় উইজেটে পরবর্তী জামাত',
                'Next congregation on large widget',
              ),
            ),
            value: p.getBool('jamaat_widget_$scope') ?? false,
            onChanged: (v) => update(p.setBool('jamaat_widget_$scope', v)),
          ),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.icon(
                icon: const Icon(Icons.qr_code),
                onPressed: data.empty ? null : showCode,
                label: NooriText(trN(c, 'QR শেয়ার', 'Share QR')),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.content_paste),
                onPressed: importTimes,
                label: NooriText(trN(c, 'কোড পেস্ট', 'Paste code')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PaintCode extends CustomPainter {
  final QrImage image;
  _PaintCode(String text)
    : image = QrImage(
        QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.M),
      );
  @override
  void paint(Canvas c, Size size) {
    final count = image.moduleCount;
    final paint =
        Paint()
          ..isAntiAlias = false
          ..color = Colors.white;
    c.drawRect(Offset.zero & size, paint);
    paint.color = Colors.black;
    final scale = size.shortestSide / (count + 8);
    for (int r = 0; r < count; r++)
      for (int col = 0; col < count; col++) {
        if (image.isDark(r, col))
          c.drawRect(
            Rect.fromLTWH((col + 4) * scale, (r + 4) * scale, scale, scale),
            paint,
          );
      }
  }

  Future<Uint8List> png() async {
    final side = (image.moduleCount + 8) * 16;
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), Size.square(side.toDouble()));
    final picture = recorder.endRecording();
    final raster = await picture.toImage(side, side);
    final bytes = await raster.toByteData(format: ui.ImageByteFormat.png);
    raster.dispose();
    picture.dispose();
    return bytes!.buffer.asUint8List();
  }

  @override
  bool shouldRepaint(_PaintCode old) => old.image != image;
}
