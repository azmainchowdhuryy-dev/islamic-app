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
    const gold = Color(0xFFFFDB83);
    const ivory = Color(0xFFFFF7E2);
    final radius = BorderRadius.circular(16);
    return Material(
      color: const Color(0xFF07372B),
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: const BorderSide(color: Color(0xFFD6AB56)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // The entire card has one accessible reading action, including the
        // visual link at the top. This keeps the header compact.
        onTap: onOpen,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final enlarged = MediaQuery.textScalerOf(context).scale(14) > 17;
            final illustrated =
                illustration != null &&
                constraints.maxWidth >= 275 &&
                !enlarged;
            return Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .2, .74, 1],
                        colors: [
                          Color(0xFF15563C),
                          Color(0xFF0B392B),
                          Color(0xFF094331),
                          Color(0xFF0B5138),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 9,
                  right: 0,
                  bottom: 0,
                  width: constraints.maxWidth * (illustrated ? .43 : .48),
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback:
                        (bounds) => const LinearGradient(
                          stops: [0, .45, 1],
                          colors: [
                            Colors.transparent,
                            Color(0xCCFFFFFF),
                            Colors.white,
                          ],
                        ).createShader(bounds),
                    child: Image.asset(
                      'assets/images/noor_emerald_mosque.webp',
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                if (illustrated) ...[
                  Positioned(
                    left: 0,
                    bottom: 0,
                    width: 83,
                    height: 76,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(-.44, .57),
                          radius: .73,
                          colors: [
                            Color(0xA8EBAB36),
                            Color(0x208AC85D),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 1,
                    child: Image.asset(
                      illustration!,
                      width: 66,
                      height: 76,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
                // Keep body copy legible on the art, and pick out the crescent
                // and silhouette at the right rather than tinting all pixels.
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, .2, .72, 1],
                          colors: [
                            const Color(0xE6073125),
                            const Color(0x74062820),
                            Color(illustrated ? 0x3F062820 : 0x97062820),
                            const Color(0x06062820),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(11, 7, 11, 8),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.menu_book_rounded,
                              color: gold,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 6),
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
                          const SizedBox(width: 5),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth * .35,
                            ),
                            child: Text(
                              '$action →',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                color: gold,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: illustrated ? 28 : 5,
                        ),
                        child: Column(
                          children: [
                            if (arabic case final String line)
                              Text(
                                line,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: ivory,
                                  fontSize: 21,
                                  height: 1.42,
                                  shadows: [
                                    Shadow(
                                      blurRadius: 7,
                                      color: Color(0xFF052217),
                                    ),
                                  ],
                                ),
                              ),
                            Text(
                              text,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ivory,
                                fontSize: 14,
                                height: 1.36,
                                shadows: [
                                  Shadow(
                                    blurRadius: 7,
                                    color: Color(0xFF052217),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 5),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xB3FCD578),
                                ),
                                borderRadius: BorderRadius.circular(14),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF175438),
                                    Color(0xFF062921),
                                  ],
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x78061F17),
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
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
      ),
    );
  }
}
