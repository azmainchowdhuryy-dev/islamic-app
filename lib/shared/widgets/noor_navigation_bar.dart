import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import 'noor_emerald_style.dart';

class NoorNavigationBar extends StatelessWidget {
  const NoorNavigationBar({
    super.key,
    required this.selectedIndex,
    required this.labels,
    required this.onSelected,
  });

  final int selectedIndex;
  final List<String> labels;
  final ValueChanged<int> onSelected;

  static const icons = [
    (Icons.home_outlined, Icons.home_rounded),
    (Icons.menu_book_outlined, Icons.menu_book_outlined),
    (Icons.auto_stories_outlined, Icons.auto_stories_outlined),
    (Icons.circle_outlined, Icons.circle_outlined),
    (Icons.grid_view_outlined, Icons.grid_view_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final duration =
        MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 240);
    return Material(
      color: const Color(0xFF041F19),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(7, 0, 7, 5),
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: const Color(0xFF1C6A50)),
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF0B4938),
                  Color(0xFF053027),
                  Color(0xFF072B22),
                ],
              ),
            ),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  top: -3,
                  bottom: 0,
                  child: IgnorePointer(
                    child: AnimatedAlign(
                      key: const ValueKey('noor-nav-indicator'),
                      alignment: AlignmentDirectional(
                        labels.length < 2
                            ? 0
                            : -1 + 2 * selectedIndex / (labels.length - 1),
                        0,
                      ),
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      child: FractionallySizedBox(
                        widthFactor: 1 / labels.length,
                        heightFactor: 1,
                        child: const CustomPaint(
                          painter: NoorArchPainter(glow: true),
                        ),
                      ),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Expanded(
                        child: Semantics(
                          selected: selectedIndex == i,
                          button: true,
                          label: labels[i],
                          onTap: () => onSelected(i),
                          excludeSemantics: true,
                          child: InkWell(
                            key: ValueKey('noor-nav-$i'),
                            borderRadius: BorderRadius.circular(21),
                            onTap: () => onSelected(i),
                            child: Container(
                              constraints: const BoxConstraints(minHeight: 67),
                              padding: const EdgeInsets.fromLTRB(2, 9, 2, 5),
                              child: Center(
                                heightFactor: 1,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (i == 3)
                                      CustomPaint(
                                        size: const Size.square(24),
                                        painter: _TasbihBeads(
                                          selectedIndex == i
                                              ? noorGold
                                              : noorIvory,
                                        ),
                                      )
                                    else
                                      Icon(
                                        selectedIndex == i
                                            ? icons[i].$2
                                            : icons[i].$1,
                                        size: 24,
                                        color:
                                            selectedIndex == i
                                                ? noorGold
                                                : noorIvory,
                                      ),
                                    const SizedBox(height: 3),
                                    MediaQuery.withClampedTextScaling(
                                      maxScaleFactor: 1.25,
                                      child: NooriText(
                                        labels[i],

                                        textAlign: TextAlign.center,

                                        style: TextStyle(
                                          fontWeight:
                                              selectedIndex == i
                                                  ? FontWeight.w900
                                                  : FontWeight.w600,
                                          letterSpacing: -.17,
                                          height: 1.02,
                                          fontSize: 11.5,
                                          color:
                                              selectedIndex == i
                                                  ? noorGold
                                                  : noorIvory,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Stylized mosque arch shared by the selected tab and weekday emblem.
class NoorArchPainter extends CustomPainter {
  const NoorArchPainter({this.glow = false});
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 8 || size.height < 8) return;
    final w = size.width;
    final h = size.height;
    final arch =
        Path()
          ..moveTo(w * .5, 1)
          ..cubicTo(w * .64, h * .14, w - 4, h * .13, w - 4, h * .38)
          ..lineTo(w - 4, h - 10)
          ..quadraticBezierTo(w - 5, h - 2, w - 15, h - 2)
          ..lineTo(15, h - 2)
          ..quadraticBezierTo(4, h - 2, 4, h - 11)
          ..lineTo(4, h * .38)
          ..cubicTo(4, h * .13, w * .36, h * .14, w * .5, 1)
          ..close();
    final rect = Offset.zero & size;
    if (glow) {
      canvas.drawPath(
        arch,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 8
          ..color = const Color(0xC4FFCF43)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
      );
    }
    canvas.drawPath(
      arch,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors:
              glow
                  ? const [
                    Color(0xFF207B52),
                    Color(0xFF032E1F),
                    Color(0xFF158854),
                  ]
                  : const [Color(0xFF207255), Color(0xFF083A2B)],
        ).createShader(rect),
    );
    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFFFFD77A)
        ..strokeWidth = glow ? 2 : 1.15,
    );
  }

  @override
  bool shouldRepaint(covariant NoorArchPainter oldDelegate) =>
      glow != oldDelegate.glow;
}

class _TasbihBeads extends CustomPainter {
  const _TasbihBeads(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = color;
    for (var index = 0; index < 14; index++) {
      final angle = 2 * math.pi * index / 14;
      canvas.drawCircle(
        center + Offset(math.cos(angle) * 9, math.sin(angle) * 9),
        1.55,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _TasbihBeads oldDelegate) =>
      color != oldDelegate.color;
}
