import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/islamic_logo_widget.dart';
import '../../../shared/widgets/noor_emerald_style.dart';

class LogoPreviewScreen extends StatelessWidget {
  const LogoPreviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: noorEmerald,
        foregroundColor: noorIvory,
        title: const Text('Noor'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          DecoratedBox(
            decoration: noorPanel(radius: 28, selected: true),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Text(
                    bn ? 'Noor-এর লোগো' : 'The Noor emblem',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: noorGold,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const FittedBox(
                    fit: BoxFit.scaleDown,
                    child: IslamicAppLogo(size: 215),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: noorGold, indent: 45, endIndent: 45),
                  Text(
                    bn ? 'নামাজের সময় ও দোয়া' : 'Prayer Times & Dua',
                    style: const TextStyle(color: noorIvory),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
