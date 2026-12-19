import 'package:material_ui/material_ui.dart';

import 'islamic_logo_widget.dart';

class NooriLaunch extends StatelessWidget {
  const NooriLaunch({super.key, this.language = 'en'});

  final String language;

  static const _branding = <String, (String, String)>{
    'en': ('Noori', 'Quran and Prayer Times'),
    'bn': ('নুড়ি', 'কুরআন ও নামাজের সময়সূচি'),
    'ar': ('نوري', 'القرآن ومواقيت الصلاة'),
    'hi': ('नूरी', 'क़ुरआन और नमाज़ के समय'),
    'ur': ('نوری', 'قرآن اور نماز کے اوقات'),
  };

  @override
  Widget build(BuildContext context) {
    final (name, subtitle) = _branding[language] ?? _branding['en']!;
    final direction = language == 'ar' || language == 'ur'
        ? TextDirection.rtl
        : TextDirection.ltr;
    return Directionality(
      textDirection: direction,
      child: ColoredBox(
        color: const Color(0xff092c22),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const IslamicAppLogo(size: 128),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(
                    inherit: false,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: Color(0xfff1d294),
                    decoration: TextDecoration.none,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    inherit: false,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xffe4d6b0),
                    decoration: TextDecoration.none,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
