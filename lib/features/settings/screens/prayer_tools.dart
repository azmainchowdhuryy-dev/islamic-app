import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/localization/bn_digits.dart';

import '../models/amal_summary.dart';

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
        content: NooriText(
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
      title: NooriText(b ? 'ওয়াক্ত ও রিমাইন্ডার সেটিংস' : 'Prayer alert settings'),
      children: [
        if (p.getBool('notifications_prayer_enabled') == true) ...[
          for (var i = 0; i < 5; i++)
            SwitchListTile(
              title: NooriText((b ? namesBn : namesEn)[i]),
              value: p.getBool('alert_${obligatory[i]}') ?? true,
              onChanged:
                  busy
                      ? null
                      : (v) =>
                          run(() => p.setBool('alert_${obligatory[i]}', v)),
            ),
          ListTile(
            title: NooriText(b ? 'কত মিনিট আগে' : 'Minutes before prayer'),
            trailing: DropdownButton<int>(
              value: p.getInt('alert_lead') ?? 0,
              items: [
                for (final n in [0, 5, 10, 15])
                  DropdownMenuItem(
                    value: n,
                    child: NooriText(localizeDigits(n, b ? 'bn' : 'en')),
                  ),
              ],
              onChanged:
                  busy ? null : (n) => run(() => p.setInt('alert_lead', n!)),
            ),
          ),
        ],
        ListTile(
          leading: const Icon(Icons.alarm),
          title: NooriText(
            b ? 'সঠিক সময়ে অ্যালার্মের অনুমতি' : 'Allow exact alarms',
          ),
          subtitle: NooriText(
            b
                ? 'অনুমতি না দিলে রিমাইন্ডারে দেরি হতে পারে।'
                : 'Without permission alerts can be delayed.',
          ),
          onTap: busy ? null : () => run(service.requestExact),
        ),
        TextButton(
          onPressed: busy ? null : () => run(() => service.testAlert(b)),
          child: NooriText(b ? 'রিমাইন্ডার পরীক্ষা করুন' : 'Send a test reminder'),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: NooriText(
            b
                ? 'ফোনের হোম স্ক্রিন চেপে ধরে Widgets থেকে Noori যোগ করুন। ৩০ দিনের মধ্যে অ্যাপ খুলে সময়সূচি হালনাগাদ করুন।'
                : 'Long press the Android home screen, select Widgets and add Noori. Open the app within 30 days to refresh schedules.',
          ),
        ),
      ],
    );
  }
}
