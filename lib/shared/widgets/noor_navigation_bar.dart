import 'package:material_ui/material_ui.dart';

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
    (Icons.menu_book_outlined, Icons.menu_book_rounded),
    (Icons.auto_stories_outlined, Icons.auto_stories_rounded),
    (Icons.fingerprint, Icons.fingerprint),
    (Icons.grid_view_outlined, Icons.grid_view_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final duration = MediaQuery.disableAnimationsOf(context)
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
            child: Row(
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
                          child: Stack(
                            alignment: Alignment.center,
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(
                                top: -7,
                                bottom: -3,
                                child: AnimatedOpacity(
                                  key: ValueKey('noor-nav-glow-$i'),
                                  opacity: selectedIndex == i ? 1 : 0,
                                  duration: duration,
                                  child: const CustomPaint(
                                    painter: NoorArchPainter(glow: true),
                                  ),
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    selectedIndex == i
                                        ? icons[i].$2
                                        : icons[i].$1,
                                    size: 24,
                                    color: selectedIndex == i
                                        ? noorGold
                                        : noorIvory,
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    labels[i],
                                    maxLines: 2,
                                    textAlign: TextAlign.center,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: selectedIndex == i
                                          ? FontWeight.w900
                                          : FontWeight.w600,
                                      letterSpacing: -.17,
                                      height: 1.02,
                                      fontSize: 10,
                                      color: selectedIndex == i
                                          ? noorGold
                                          : noorIvory,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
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

/// Stylized mosque arch shared by the selected tab and weekday emblem.
class NoorArchPainter extends CustomPainter {
  const NoorArchPainter({this.glow = false});
  final bool glow;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 8 || size.height < 8) return;
    final w = size.width;
    final h = size.height;
    final arch = Path()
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
          ..strokeWidth = 3
          ..color = const Color(0x99FFD055)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
    }
    canvas.drawPath(
      arch,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF207255), Color(0xFF083A2B)],
        ).createShader(rect),
    );
    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..color = const Color(0xFFFFD77A)
        ..strokeWidth = 1.15,
    );
  }

  @override
  bool shouldRepaint(covariant NoorArchPainter oldDelegate) =>
      glow != oldDelegate.glow;
}
