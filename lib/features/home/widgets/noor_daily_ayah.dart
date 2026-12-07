import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../../core/localization/bn_digits.dart';

const _rotation = <(int, int, String)>[
  (94, 6, 'Indeed, with hardship comes ease.'),
  (93, 5, 'Your Lord will surely give you, and you will be pleased.'),
  (97, 3, 'The Night of Decree is better than a thousand months.'),
  (95, 4, 'We created humankind in the finest form.'),
  (93, 11, 'And speak of the blessings of your Lord.'),
  (112, 1, 'Say: He is Allah, the One.'),
  (108, 1, 'Indeed, We have granted you abundant goodness.'),
];

(int, int, String) _reference(DateTime date) =>
    _rotation[DateTime.utc(
          date.year,
          date.month,
          date.day,
        ).difference(DateTime.utc(2026)).inDays %
        _rotation.length];

final _bundledSurahs = rootBundle
    .loadString('assets/data/short_surahs.json')
    .then(
      (raw) =>
          (jsonDecode(raw) as Map<String, dynamic>)['surahs'] as List<dynamic>,
    );

class NoorDailyAyah extends StatelessWidget {
  const NoorDailyAyah({
    super.key,
    required this.date,
    required this.language,
    required this.onOpen,
  });
  final DateTime date;
  final String language;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final bn = language == 'bn';
    final (surah, ayah, meaning) = _reference(date);
    return FutureBuilder<List<dynamic>>(
      future: _bundledSurahs,
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final chapter = snapshot.data!.cast<Map<String, dynamic>>().firstWhere(
          (x) => x['number'] == surah,
        );
        final verse = (chapter['verses'] as List<dynamic>)
            .cast<Map<String, dynamic>>()
            .firstWhere((x) => x['number'] == ayah);
        final citation = localizeDigits('$surah:$ayah', language);
        return NoorDailyCard(
          key: const Key('home_daily_ayah'),
          illustration: 'assets/images/noor_home_ayah_lantern.webp',
          title: bn ? 'আজকের আয়াত' : 'Daily Ayah',
          text: bn ? verse['translation'] as String : meaning,
          arabic: verse['arabic'] as String,
          source:
              bn ? '${chapter['name_bn']} · $citation' : 'Quran · $citation',
          action: bn ? 'দেখুন' : 'View',
          onOpen: onOpen,
        );
      },
    );
  }
}

class NoorDailyCard extends StatelessWidget {
  const NoorDailyCard({
    super.key,
    required this.title,
    required this.text,
    required this.source,
    required this.action,
    required this.onOpen,
    this.arabic,
    this.illustration,
  });
  final String title, text, source, action;
  final String? arabic;
  final String? illustration;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD878);
    const ivory = Color(0xFFFFF6DF);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFAF8A43)),
        image: const DecorationImage(
          image: AssetImage('assets/images/noor_emerald_mosque.webp'),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          colorFilter: ColorFilter.mode(Color(0xB0062E24), BlendMode.srcOver),
        ),
        gradient: const RadialGradient(
          center: Alignment.bottomRight,
          radius: 1.55,
          colors: [Color(0xFF187553), Color(0xFF083A2A), Color(0xFF082E24)],
        ),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final illustrated =
              illustration != null && constraints.maxWidth >= 285;
          return Stack(
            children: [
              if (illustrated)
                Positioned(
                  bottom: 2,
                  left: 2,
                  child: Image.asset(
                    illustration!,
                    width: 59,
                    height: 65,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(11, 0, 10, 7),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.menu_book_outlined,
                          color: gold,
                          size: 21,
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: gold,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: onOpen,
                          child: Text(
                            '$action →',
                            style: const TextStyle(color: gold),
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: EdgeInsets.only(left: illustrated ? 40 : 0),
                      child: Column(
                        children: [
                          if (arabic case final String line)
                            Text(
                              line,
                              textDirection: TextDirection.rtl,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ivory,
                                fontSize: 22,
                                height: 1.35,
                              ),
                            ),
                          Text(
                            text,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ivory,
                              fontSize: 14,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 4),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border.all(
                                color: const Color(0xAAFFD878),
                              ),
                              borderRadius: BorderRadius.circular(14),
                              color: const Color(0xFF063324),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 2,
                              ),
                              child: Text(
                                source,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: gold,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
