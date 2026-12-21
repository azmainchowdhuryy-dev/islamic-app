import '../../../core/services/companion_schedule.dart';
import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/noori_labels.dart';
import '../models/amal_summary.dart';

class PrayerTools extends StatefulWidget {
  const PrayerTools(this.prefs, this.bn, {super.key});
  final SharedPreferences prefs;
  final bool bn;
  @override
  State<PrayerTools> createState() => _ToolsState();
}

class _ToolsState extends State<PrayerTools> with WidgetsBindingObserver {
  final service = NoorNotificationService.instance;
  bool busy = false;
  ({bool allowed, bool exact, String? name, DateTime? time})? status;
  bool failed = false;
  Timer? _timer;
  late bool _enabled;
  String get lang =>
      widget.prefs.getString('lang') ?? (widget.bn ? 'bn' : 'en');
  String t(String s) => uiLabel(lang, s);
  String digits(Object value) => AppStrings(lang).digits(value);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enabled = widget.prefs.getBool('notifications_prayer_enabled') ?? false;
    _refresh();
  }

  @override
  void didUpdateWidget(PrayerTools oldWidget) {
    super.didUpdateWidget(oldWidget);
    final enabled =
        widget.prefs.getBool('notifications_prayer_enabled') ?? false;
    if (_enabled != enabled) {
      _enabled = enabled;
      _refresh();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !busy) _refresh(sync: true);
  }

  int revision = 0;
  Future<void> _refresh({bool sync = false}) async {
    final request = ++revision;
    _timer?.cancel();
    try {
      if (sync) await service.syncFromPreferences(widget.prefs);
      if (!mounted || request != revision) return;
      final result = await service.status(widget.prefs);
      if (!mounted || request != revision) return;
      setState(() {
        status = result;
        failed = false;
      });
      final next = result.time;
      if (next != null)
        _timer = Timer(
          next.difference(DateTime.now()) + const Duration(seconds: 1),
          _refresh,
        );
    } catch (_) {
      if (mounted && request == revision)
        setState(() {
          failed = true;
          status = null;
        });
    }
  }

  Future<void> run(Future<bool> Function() action, {bool test = false}) async {
    if (busy) return;
    setState(() => busy = true);
    var ok = false;
    try {
      ok = await action();
      if (mounted) await _refresh(sync: !test);
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() => busy = false);
    if (!ok || test)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: NooriText(
            ok
                ? t('Scheduled for one minute from now')
                : t('No reminder permission'),
          ),
        ),
      );
  }

  Future<bool> _enable() async {
    if (await service.requestPermission()) return true;
    await const MethodChannel('noori/alerts').invokeMethod<void>('settings');
    return true;
  }

  Widget _line(
    String title,
    bool enabled,
    String detail,
    Future<bool> Function() request,
  ) => ListTile(
    leading: Icon(
      enabled ? Icons.check_circle : Icons.warning_amber_rounded,
      color: enabled ? Colors.green : Colors.deepOrange,
    ),
    title: NooriText(t(title)),
    subtitle: NooriText(detail),
    trailing: enabled ? null : const Icon(Icons.chevron_right),
    onTap: enabled || busy ? null : () => run(request),
  );
  @override
  Widget build(BuildContext context) {
    final p = widget.prefs, s = status, at = s?.time;
    final format =
        at == null
            ? t('Not scheduled')
            : digits(
              '${s?.name} · ${at.day}/${at.month} · ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}',
            );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const Key('noori_notification_status'),
          child: Column(
            children: [
              ListTile(
                title: NooriText(
                  t('Notification status'),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                trailing: IconButton(
                  tooltip: t('Refresh schedule'),
                  icon: const Icon(Icons.refresh),
                  onPressed: busy ? null : () => run(() async => true),
                ),
              ),
              if (busy || s == null && !failed) const LinearProgressIndicator(),
              if (failed)
                TextButton(
                  onPressed: () => _refresh(sync: true),
                  child: NooriText(t('Check again')),
                ),
              if (s != null) ...[
                _line(
                  'Notifications',
                  s.allowed,
                  t(s.allowed ? 'Allowed' : 'Enable permission'),
                  _enable,
                ),
                _line(
                  'Exact alarms',
                  s.exact,
                  s.exact
                      ? t('Allowed')
                      : '${t("May arrive late")} · ${t("Enable permission")}',
                  service.requestExact,
                ),
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: NooriText(t('Next reminder')),
                  subtitle: NooriText(_enabled ? format : t('Not scheduled')),
                ),
              ],
              TextButton.icon(
                onPressed:
                    busy
                        ? null
                        : () =>
                            run(() => service.delayedTest(lang), test: true),
                icon: const Icon(Icons.timer_outlined),
                label: NooriText(t('Test in one minute')),
              ),
            ],
          ),
        ),
        ExpansionTile(
          title: NooriText(t('Prayer alert settings')),
          children: [
            if (_enabled) ...[
              for (final key in obligatory)
                Column(
                  children: [
                    SwitchListTile(
                      title: NooriText(AppStrings(lang).t(key)),
                      value: p.getBool('alert_$key') ?? true,
                      onChanged:
                          busy
                              ? null
                              : (v) => run(() => p.setBool('alert_$key', v)),
                    ),
                    if (p.getBool('alert_$key') != false)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: NooriText(t('Minutes before prayer')),
                            ),
                            const SizedBox(width: 12),
                            DropdownButton<int>(
                              key: ValueKey('alert_lead_$key'),
                              value: prayerLead(p, key),
                              items: [
                                for (final n in [0, 5, 10, 15, 20, 30])
                                  DropdownMenuItem(
                                    value: n,
                                    child: NooriText(digits(n)),
                                  ),
                              ],
                              itemHeight: null,
                              onChanged:
                                  busy
                                      ? null
                                      : (n) => run(
                                        () => p.setInt('alert_lead_$key', n!),
                                      ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
            ],
            Padding(
              padding: const EdgeInsets.all(12),
              child: NooriText(
                t('Add a small or large Noori widget from your home screen.'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
