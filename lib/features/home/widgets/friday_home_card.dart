import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/widgets/noor_emerald_style.dart';

class FridayHomeCard extends StatelessWidget {
  const FridayHomeCard({
    super.key,
    required this.bengali,
    required this.ramadan,
    required this.onDarud,
    required this.onKahf,
  });

  final bool bengali, ramadan;
  final VoidCallback onDarud, onKahf;

  @override
  Widget build(BuildContext context) {
    final border = BorderRadius.circular(19);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: noorPanel(radius: 19),
      foregroundDecoration: BoxDecoration(
        borderRadius: border,
        border: Border.all(
          color: ramadan ? noorGold : const Color(0xFF9F9F65),
          width: ramadan ? 1.3 : 1,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Align(
              alignment: Alignment.centerRight,
              child: FractionallySizedBox(
                widthFactor: .56,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage(
                        ramadan
                            ? 'assets/images/noor_prayer_dawn.webp'
                            : 'assets/images/noor_emerald_mosque.webp',
                      ),
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                    ),
                  ),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          const Color(0xFF164D3C),
                          const Color(0xE617493A),
                          ramadan
                              ? const Color(0x5A402509)
                              : const Color(0x490A352C),
                        ],
                        stops: const [0, .36, 1],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(9),
                      color: const Color(0xFF214B38),
                      border: Border.all(color: const Color(0x77FFDA81)),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: NooriText(
                        ramadan
                            ? (bengali ? 'রমজানের জুমা' : 'Jumu’ah in Ramadan')
                            : (bengali ? 'সাপ্তাহিক ঈদ' : 'Weekly Eid'),
                        key: const Key('home_friday_badge'),
                        style: const TextStyle(
                          color: noorGold,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                NooriText(
                  bengali ? 'আজ পবিত্র জুমার দিন' : 'Today is Jumu’ah',
                  style: const TextStyle(
                    color: noorIvory,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                if (ramadan)
                  NooriText(
                    bengali ? 'সাপ্তাহিক ঈদ' : 'Weekly Eid',
                    style: const TextStyle(
                      color: noorGold,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 4,
                  children: [
                    FilledButton.tonal(
                      key: const Key('home_friday_darud'),
                      onPressed: onDarud,
                      style: FilledButton.styleFrom(
                        backgroundColor: noorGold,
                        foregroundColor: noorEmerald,
                      ),
                      child: NooriText(bengali ? 'দরুদ পড়ুন' : 'Read salawat'),
                    ),
                    OutlinedButton(
                      key: const Key('home_friday_kahf'),
                      onPressed: onKahf,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: noorIvory,
                        backgroundColor: const Color(0xEF123D31),
                        side: const BorderSide(color: noorGold),
                      ),
                      child: NooriText(bengali ? 'সূরা আল-কাহফ' : 'Surah Al-Kahf'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class FridayDarudScreen extends StatelessWidget {
  const FridayDarudScreen({super.key, required this.bengali});

  final bool bengali;

  @override
  Widget build(BuildContext context) {
    final title = bengali ? 'জুমার দিনের দরুদ' : 'Friday salawat';
    Widget section(List<Widget> children) => Container(
      padding: const EdgeInsets.all(15),
      decoration: noorPanel(radius: 17),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
    Widget source(String label, String url) => Align(
      alignment: Alignment.centerLeft,
      child: TextButton(
        onPressed:
            () =>
                launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication),
        style: TextButton.styleFrom(foregroundColor: noorGold),
        child: NooriText(label),
      ),
    );
    Widget phrase(String arabic, String pronunciation, String meaning) =>
        section([
          NooriText(
            arabic,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: const TextStyle(color: noorGold, fontSize: 26, height: 1.6),
          ),
          const SizedBox(height: 7),
          NooriText(
            pronunciation,
            style: const TextStyle(
              color: noorIvory,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          NooriText(meaning, style: const TextStyle(color: noorIvory, height: 1.4)),
        ]);

    return Scaffold(
      key: const Key('friday_darud_screen'),
      backgroundColor: noorEmerald,
      appBar: noorMasthead(title: title, actions: const []),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            section([
              NooriText(
                bengali
                    ? 'কুরআনে নবী ﷺ-এর প্রতি দরুদ ও সালাম পাঠের নির্দেশ আছে। হাদিসে শুক্রবার বেশি করে দরুদ পড়তে উৎসাহ দেওয়া হয়েছে।'
                    : 'The Quran calls believers to send blessings and peace upon the Prophet ﷺ. A hadith encourages sending more blessings on Fridays.',
                style: const TextStyle(color: noorIvory, height: 1.5),
              ),
              source(
                bengali ? 'কুরআন ৩৩:৫৬' : 'Quran 33:56',
                'https://quran.com/33/56',
              ),
              source(
                bengali ? 'সুনান আবু দাউদ ১০৪৭' : 'Sunan Abi Dawud 1047',
                'https://sunnah.com/abudawud:1047',
              ),
              source(
                bengali
                    ? 'সাপ্তাহিক ঈদ: ইবন মাজাহ ১০৯৮'
                    : 'Weekly Eid: Ibn Majah 1098',
                'https://sunnah.com/ibnmajah:1098',
              ),
            ]),
            const SizedBox(height: 10),
            phrase(
              'اللَّهُمَّ صَلِّ وَسَلِّمْ عَلَىٰ نَبِيِّنَا مُحَمَّدٍ',
              bengali
                  ? 'আল্লাহুম্মা সাল্লি ওয়া সাল্লিম আলা নাবিয়্যিনা মুহাম্মাদ'
                  : 'Allahumma salli wa sallim ‘ala nabiyyina Muhammad',
              bengali
                  ? 'হে আল্লাহ, আমাদের নবী মুহাম্মদের প্রতি দরুদ ও শান্তি বর্ষণ করুন।'
                  : 'O Allah, send blessings and peace upon our Prophet Muhammad.',
            ),
            const SizedBox(height: 10),
            phrase(
              'صَلَّى اللَّهُ عَلَيْهِ وَسَلَّمَ',
              bengali
                  ? 'সাল্লাল্লাহু আলাইহি ওয়া সাল্লাম'
                  : 'Sallallahu ‘alayhi wa sallam',
              bengali
                  ? 'আল্লাহ তাঁর প্রতি দরুদ ও শান্তি বর্ষণ করুন।'
                  : 'May Allah send blessings and peace upon him.',
            ),
          ],
        ),
      ),
    );
  }
}
