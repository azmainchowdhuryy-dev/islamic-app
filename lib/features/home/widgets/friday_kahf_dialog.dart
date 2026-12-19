import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../shared/widgets/noor_emerald_style.dart';
import '../../quran/screens/short_surahs_screen.dart';

const int fridayKahfSurahNumber = 18;
const fridayKahfDelay = Duration(minutes: 2);
const fridayKahfShownKey = 'noor_friday_kahf_shown_on';

/// Only read/download via the normal Quran loader, and only after tapping Read.
final fridayKahfReaderProvider = FutureProvider.autoDispose
    .family<ShortSurah, bool>((ref, english) async {
      final surah = await loadSurahByNumber(fridayKahfSurahNumber);
      return english ? withEnglishIfAvailable(surah) : surah;
    });

class FridayKahfDialog extends StatelessWidget {
  const FridayKahfDialog({super.key, required this.language});
  final String language;

  @override
  Widget build(BuildContext context) {
    final bn = language == 'bn';
    const gold = Color(0xFFEED08B);
    const text = Color(0xFFFFF0CE);
    return Dialog(
      key: const Key('friday_kahf_popup'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      backgroundColor: const Color(0xFF093B31),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: const BorderSide(color: Color(0xFF527F67)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 410),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                alignment: Alignment.topRight,
                children: [
                  const SizedBox(
                    height: 136,
                    width: double.infinity,
                    child: ExcludeSemantics(
                      child: CustomPaint(painter: _KahfArt()),
                    ),
                  ),
                  IconButton(
                    tooltip: bn ? 'বন্ধ করুন' : 'Close',
                    color: gold,
                    onPressed: () => Navigator.pop(context, false),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 5, 18, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    NooriText(
                      bn ? 'জুমার দিনের স্মরণ' : 'Friday reminder',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const NooriText(
                      'سُورَةُ الْكَهْفِ',
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: gold, fontSize: 27, height: 1.45),
                    ),
                    const SizedBox(height: 4),
                    NooriText(
                      bn ? 'সূরা আল-কাহফ' : 'Surah Al-Kahf',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: text,
                        fontSize: 29,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    NooriText(
                      bn ? 'সূরা ১৮ · ১১০ আয়াত' : 'Surah 18 · 110 verses',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFBED6C1)),
                    ),
                    const SizedBox(height: 17),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF164339),
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: const Color(0xFF527F67)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          children: [
                            NooriText(
                              bn
                                  ? 'শুক্রবার কেন সূরা আল-কাহফ পড়ব?'
                                  : 'Why read Surah Al-Kahf on Friday?',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: gold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 7),
                            NooriText(
                              bn
                                  ? 'হাদিসে এসেছে, শুক্রবার সূরা আল-কাহফ পড়লে দুই জুমার মাঝের সময়টুকু নূরে আলোকিত হয়।'
                                  : 'A hadith describes a light between the two Fridays for someone who recites Surah Al-Kahf on Friday.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: text, height: 1.45),
                            ),
                            const SizedBox(height: 7),
                            NooriText(
                              bn
                                  ? 'সূত্র: মিশকাতুল মাসাবীহ ২১৭৫'
                                  : 'Source: Mishkat al-Masabih 2175',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFFBED6C1),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      key: const Key('friday_kahf_read'),
                      style: FilledButton.styleFrom(
                        foregroundColor: const Color(0xFF10392E),
                        backgroundColor: gold,
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: NooriText(bn ? 'সূরা পড়ুন' : 'Read Surah'),
                    ),
                    TextButton(
                      key: const Key('friday_kahf_dismiss'),
                      onPressed: () => Navigator.pop(context, false),
                      style: TextButton.styleFrom(foregroundColor: text),
                      child: NooriText(bn ? 'এখন নয়' : 'Not now'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FridayKahfReader extends ConsumerWidget {
  const FridayKahfReader({super.key, required this.language});
  final String language;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bn = language == 'bn';
    final provider = fridayKahfReaderProvider(!bn);
    final reading = ref.watch(provider);
    return reading.when(
      data: (surah) => ShortSurahDetailScreen(surah: surah),
      loading:
          () => Scaffold(
            backgroundColor: noorEmerald,
            appBar: noorAppBar(title: bn ? 'সূরা আল-কাহফ' : 'Surah Al-Kahf'),
            body: const Center(
              child: CircularProgressIndicator(color: noorGold),
            ),
          ),
      error:
          (_, __) => Scaffold(
            backgroundColor: noorEmerald,
            appBar: noorAppBar(title: bn ? 'সূরা আল-কাহফ' : 'Surah Al-Kahf'),
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    NooriText(
                      bn
                          ? 'সূরাটি লোড হয়নি। আগে ডাউনলোড করা না থাকলে ইন্টারনেট লাগবে।'
                          : 'Could not load the surah. Connect to the internet if it has not been downloaded.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: noorIvory),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => ref.invalidate(provider),
                      child: NooriText(bn ? 'আবার চেষ্টা করুন' : 'Try again'),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }
}

class _KahfArt extends CustomPainter {
  const _KahfArt();

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint();
    canvas.drawRect(
      Offset.zero & size,
      p
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF103D33), Color(0xFF235F4A)],
        ).createShader(Offset.zero & size),
    );
    p.shader = null;
    canvas.save();
    canvas.translate(size.width / 2, 0);
    final scale = size.width.clamp(0, 370) / 350;
    canvas.scale(scale, size.height / 136);
    void poly(List<Offset> pts, Color color) {
      canvas.drawPath(Path()..addPolygon(pts, true), p..color = color);
    }

    // The hills and open-book artwork echo the approved preview.
    poly(const [
      Offset(-240, 136),
      Offset(-240, 111),
      Offset(-159, 91),
      Offset(-118, 110),
      Offset(-74, 102),
      Offset(-15, 123),
      Offset(81, 106),
      Offset(130, 92),
      Offset(240, 116),
      Offset(240, 136),
    ], const Color(0xFF185740));
    poly(const [
      Offset(-240, 136),
      Offset(-240, 125),
      Offset(-171, 116),
      Offset(-120, 126),
      Offset(-87, 116),
      Offset(-20, 134),
      Offset(54, 126),
      Offset(136, 110),
      Offset(240, 127),
      Offset(240, 136),
    ], const Color(0xFF104436));
    for (final x in const [-151.0, -119.0, -82.0, 91.0, 121.0, 149.0]) {
      final y = 23 + (x.toInt().abs() % 37);
      poly([
        Offset(x, y - 2.5),
        Offset(x + 2.5, y.toDouble()),
        Offset(x, y + 2.5),
        Offset(x - 2.5, y.toDouble()),
      ], const Color(0xFFEAC77E));
    }
    canvas.drawCircle(
      const Offset(91, 35),
      14,
      p..color = const Color(0xFFEAC77E),
    );
    canvas.drawCircle(
      const Offset(97, 29),
      13,
      p..color = const Color(0xFF15483A),
    );
    final arch =
        Path()
          ..moveTo(-62, 118)
          ..lineTo(-62, 76)
          ..quadraticBezierTo(-58, 35, 0, 23)
          ..quadraticBezierTo(58, 35, 62, 76)
          ..lineTo(62, 118);
    canvas.drawPath(
      arch,
      p
        ..color = const Color(0xFFB5AF70)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    p.style = PaintingStyle.fill;
    poly(const [
      Offset(-44, 72),
      Offset(-22, 73),
      Offset(0, 91),
      Offset(22, 73),
      Offset(44, 72),
      Offset(44, 100),
      Offset(23, 104),
      Offset(0, 115),
      Offset(-23, 104),
      Offset(-44, 100),
    ], const Color(0xFFEAC77E));
    p
      ..color = const Color(0xFF846C3C)
      ..strokeWidth = 1.5;
    canvas.drawLine(const Offset(0, 91), const Offset(0, 113), p);
    for (final side in [-1, 1]) {
      canvas.drawLine(Offset(side * 9, 93), Offset(side * 35, 83), p);
      canvas.drawLine(Offset(side * 9, 101), Offset(side * 35, 91), p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KahfArt oldDelegate) => false;
}
