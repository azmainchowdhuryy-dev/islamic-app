import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../../../core/services/app_health.dart';
import '../../../core/localization/noori_labels.dart';
import '../../../shared/widgets/noori_text.dart';

class HealthPanel extends StatefulWidget {
  const HealthPanel({super.key});
  @override
  State<HealthPanel> createState() => _HealthPanelState();
}

class _HealthPanelState extends State<HealthPanel> {
  Map<String, String> values = {};
  Future<void> _refresh() async {
    final data = await AppHealth.report();
    if (mounted) setState(() => values = data);
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;
    final bn = lang == 'bn';
    const labels = {
      'Home ready after Dart start': 'Dart চালু থেকে হোম প্রস্তুত',
      'Slow frames / rendered': 'ধীর ফ্রেম / মোট ফ্রেম',
      'Session errors': 'এই সেশনে ত্রুটি',
      'Android exits sampled': 'Android-এ সাম্প্রতিক বন্ধের নমুনা',
      'Crashes in sample': 'নমুনায় ক্র্যাশ',
      'ANRs in sample': 'নমুনায় সাড়া না দেওয়া',
    };
    return ExpansionTile(
      leading: const Icon(Icons.monitor_heart_outlined),
      title: NooriText(uiLabel(lang, 'App health')),
      onExpansionChanged: (open) {
        if (open) _refresh();
      },
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: NooriText(
            bn
                ? 'শুধু এই ফোনের তথ্য। কোনো নাম, লোকেশন বা আমলের রেকর্ড রিপোর্টে নেই। N/A মানে তথ্য পাওয়া যায়নি।'
                : 'On this phone only. No names, locations or worship history. N/A means unavailable.',
          ),
        ),
        for (final e in values.entries)
          ListTile(
            dense: true,
            title: NooriText(
              bn
                  ? labels[e.key] ?? e.key.replaceFirst('Errors', 'ত্রুটি')
                  : e.key,
            ),
            subtitle: NooriText(e.value),
          ),
        Wrap(
          children: [
            TextButton(
              onPressed: _refresh,
              child: NooriText(uiLabel(lang, 'Check again')),
            ),
            TextButton(
              onPressed:
                  values.isEmpty
                      ? null
                      : () async {
                        await Clipboard.setData(
                          ClipboardData(
                            text: [
                              'Noori Android',
                              for (final e in values.entries)
                                '${e.key}  ${e.value}',
                            ].join('\n'),
                          ),
                        );
                        if (context.mounted)
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: NooriText(
                                bn ? 'রিপোর্ট কপি হয়েছে' : 'Report copied',
                              ),
                            ),
                          );
                      },
              child: NooriText(bn ? 'রিপোর্ট কপি করুন' : 'Copy report'),
            ),
          ],
        ),
      ],
    );
  }
}
