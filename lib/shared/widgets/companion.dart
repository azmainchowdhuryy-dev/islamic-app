import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'noori_text.dart';
import '../../core/localization/noori_labels.dart';

String trN(
  BuildContext c,
  String bn,
  String en, [
  String? hi,
  String? ur,
  String? ar,
]) => switch (Localizations.localeOf(c).languageCode) {
  'bn' => bn,
  'hi' => hi ?? en,
  'ur' => ur ?? en,
  'ar' => ar ?? en,
  _ => extraLabel(Localizations.localeOf(c).languageCode, en),
};

/// Keep short page titles readable when the language or text size changes.
Widget companionTitle(String title) => FittedBox(
  fit: BoxFit.scaleDown,
  alignment: Alignment.centerLeft,
  child: NooriText(title, maxLines: 1, softWrap: false),
);

Future<void> openN(BuildContext c, Widget page) async {
  await Navigator.of(c).push(MaterialPageRoute<void>(builder: (_) => page));
}

void messageN(BuildContext c, String msg) {
  if (!c.mounted) return;
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: NooriText(msg)));
}

Future<String?> askN(
  BuildContext c,
  String title, {
  String value = '',
  int limit = 50,
  int lines = 1,
  bool numeric = false,
}) async {
  var text = value;
  return showDialog<String>(
    context: c,
    builder:
        (d) => AlertDialog(
          title: NooriText(title),
          content: SingleChildScrollView(
            child: TextFormField(
              autofocus: true,
              initialValue: value,
              maxLength: limit,
              maxLines: lines,
              textDirection:
                  numeric
                      ? TextDirection.ltr
                      : writingDirection(
                        Localizations.localeOf(c).languageCode,
                      ),
              keyboardType:
                  numeric ? TextInputType.number : TextInputType.multiline,
              onChanged: (v) => text = v,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: NooriText(MaterialLocalizations.of(d).cancelButtonLabel),
            ),
            FilledButton(
              onPressed: () {
                if (text.trim().isNotEmpty) Navigator.pop(d, text.trim());
              },
              child: NooriText(MaterialLocalizations.of(d).okButtonLabel),
            ),
          ],
        ),
  );
}

Future<bool> confirmN(BuildContext c, String title, String detail) async =>
    (await showDialog<bool>(
      context: c,
      builder:
          (d) => AlertDialog(
            title: NooriText(title),
            content: SingleChildScrollView(child: NooriText(detail)),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d),
                child: NooriText(MaterialLocalizations.of(d).cancelButtonLabel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: NooriText(MaterialLocalizations.of(d).okButtonLabel),
              ),
            ],
          ),
    )) ==
    true;

String reportLabel(BuildContext c) => trN(
  c,
  'ভুল রিপোর্ট করুন',
  'Report an error',
  'त्रुटि की सूचना दें',
  'غلطی کی اطلاع دیں',
  'الإبلاغ عن خطأ',
);

Future<void> reportN(BuildContext c, String source, {String? publisher}) async {
  final note = await askN(
    c,
    '${reportLabel(c)} · $source',
    limit: 800,
    lines: 4,
  );
  if (note == null || !c.mounted) return;
  final body = '$source\n$note';
  final url = Uri(
    scheme: 'mailto',
    path: 'azmain93@gmail.com',
    query:
        'subject=${Uri.encodeComponent("Noori · $source")}&body=${Uri.encodeComponent(body)}',
  );
  if (publisher != null) {
    if (await confirmN(
      c,
      'QuranEnc.com',
      trN(
        c,
        'অনুবাদ নিয়ে মন্তব্য সরাসরি প্রকাশককে জানাতে চান? বাতিল করলে নূরীর জন্য ইমেল খুলবে।',
        'Open the publisher’s page for translation feedback? Cancel to draft an email to Noori.',
      ),
    )) {
      try {
        if (await launchUrl(
          Uri.parse(publisher),
          mode: LaunchMode.externalApplication,
        ))
          return;
      } catch (_) {}
    }
  }
  try {
    if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (!c.mounted) return;
  await Clipboard.setData(ClipboardData(text: body));
  if (c.mounted)
    messageN(
      c,
      trN(
        c,
        'রিপোর্ট কপি হয়েছে। পাঠান azmain93@gmail.com',
        'Report copied. Send to azmain93@gmail.com',
      ),
    );
}

class ActionN extends StatelessWidget {
  const ActionN(this.icon, this.title, this.tap, {this.detail, super.key});
  final IconData icon;
  final String title;
  final VoidCallback tap;
  final String? detail;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
      title: NooriText(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: detail == null ? null : NooriText(detail!),
      trailing: const Icon(Icons.chevron_right),
      onTap: tap,
    ),
  );
}
