import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:url_launcher/url_launcher.dart';

import 'noor_emerald_style.dart';

final _noorPlayStoreApp = Uri.parse(
  'market://details?id=com.azmain.islamic_app',
);
final _noorPlayStoreWeb = Uri.https('play.google.com', '/store/apps/details', {
  'id': 'com.azmain.islamic_app',
});

/// Open Noori's own listing. Google Play handles review availability and sign-in.
Future<bool> openNoorPlayStoreListing() async {
  for (final uri in [_noorPlayStoreApp, _noorPlayStoreWeb]) {
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } on PlatformException {
      // Retry with HTTPS if this device does not handle the market scheme.
    } on MissingPluginException {
      // This target does not support launching an external app.
    }
  }
  return false;
}

class NoorRatingCard extends StatelessWidget {
  const NoorRatingCard({
    super.key,
    required this.bengali,
    this.onEmeraldSurface = false,
  });

  final bool bengali;
  final bool onEmeraldSurface;

  Future<void> _open(BuildContext context) async {
    final opened = await openNoorPlayStoreListing();
    if (!context.mounted || opened) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: NooriText(
          bengali ? 'Play Store খোলা যায়নি।' : 'Could not open Google Play.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = onEmeraldSurface || theme.brightness == Brightness.dark;
    final colors = theme.colorScheme;
    final accent = dark ? noorGold : colors.primary;
    final foreground = dark ? noorIvory : colors.onSurface;
    final radius = BorderRadius.circular(16);
    return Material(
      color: dark ? const Color(0xFF104736) : colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(
          color: dark ? const Color(0xFFC5A65D) : colors.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        leading: Icon(Icons.star_outline_rounded, color: accent),
        title: NooriText(
          bengali ? 'নূরীকে রেটিং দিন' : 'Rate Noori',
          style: TextStyle(color: foreground, fontWeight: FontWeight.w800),
        ),
        subtitle: NooriText(
          bengali
              ? 'Google Play-তে আপনার মতামত দিন'
              : 'Leave a rating on Google Play',
          style: TextStyle(color: foreground),
        ),
        trailing: Icon(Icons.open_in_new_rounded, color: accent, size: 19),
        onTap: () => _open(context),
      ),
    );
  }
}
