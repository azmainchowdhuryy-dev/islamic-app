part of 'short_surahs_screen.dart';

class _ReaderStatusPill extends StatelessWidget {
  const _ReaderStatusPill({
    super.key,
    required this.text,
    required this.fill,
    required this.ink,
    required this.border,
  });

  final String text;
  final Color fill, ink, border;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(40),
      border: Border.all(color: border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    child: NooriText(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: ink, fontSize: 11.5, fontWeight: FontWeight.w700),
    ),
  );
}

class _ReaderPlaybackButton extends StatelessWidget {
  const _ReaderPlaybackButton({
    super.key,
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
    required this.border,
    required this.onPressed,
    this.loading = false,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final Color foreground, background, border;
  final VoidCallback? onPressed;
  final bool loading, primary;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      side: BorderSide(color: primary ? Colors.transparent : border),
      backgroundColor: background,
      disabledBackgroundColor: background.withValues(alpha: .7),
      foregroundColor: foreground,
      disabledForegroundColor: foreground.withValues(alpha: .65),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(primary ? 26 : 13),
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox.square(
            dimension: 17,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        else
          Icon(icon, size: primary ? 25 : 20),
        const SizedBox(height: 2),
        NooriText(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _ReaderZoomControls extends StatelessWidget {
  const _ReaderZoomControls({
    required this.scale,
    required this.english,
    required this.ink,
    required this.onChange,
  });

  final double scale;
  final bool english;
  final Color ink;
  final ValueChanged<double> onChange;

  @override
  Widget build(BuildContext context) {
    final percent = '${(scale * 100).round()}%';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('quran_reader_zoom_out'),
          color: ink,
          tooltip: english ? 'Smaller text' : 'লেখা ছোট করুন',
          onPressed: scale <= .805 ? null : () => onChange(scale - .1),
          icon: const Icon(Icons.remove, size: 18),
        ),
        TextButton(
          key: const Key('quran_reader_zoom_reset'),
          onPressed: () => onChange(1),
          style: TextButton.styleFrom(
            foregroundColor: ink,
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
          ),
          child: NooriText(english ? percent : toBengaliDigits(percent)),
        ),
        IconButton(
          key: const Key('quran_reader_zoom_in'),
          color: ink,
          tooltip: english ? 'Larger text' : 'লেখা বড় করুন',
          onPressed: scale >= 1.995 ? null : () => onChange(scale + .1),
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}

class _QuietSurahCover extends CustomPainter {
  const _QuietSurahCover({required this.chapter, required this.dark});

  final int chapter;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final hue = (chapter * 137.508) % 360;
    final wash =
        HSLColor.fromAHSL(
          dark ? .23 : .25,
          hue,
          .25,
          dark ? .33 : .65,
        ).toColor();
    final gold = dark ? const Color(0xFFB59954) : const Color(0xFF8D7244);
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [wash, wash.withValues(alpha: .005)],
        ).createShader(bounds),
    );
    final shoulder = .19 + (chapter % 7) * .008;
    final arch =
        Path()
          ..moveTo(0, h * .98)
          ..quadraticBezierTo(w * .06, h * .76, w * shoulder, h * .67)
          ..cubicTo(w * .24, h * .17, w * .41, h * .28, w * .50, h * .05)
          ..cubicTo(
            w * .59,
            h * .28,
            w * .76,
            h * .17,
            w * (1 - shoulder),
            h * .67,
          )
          ..quadraticBezierTo(w * .94, h * .76, w, h * .98);
    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          colors: [
            gold.withValues(alpha: .16),
            gold,
            gold.withValues(alpha: .16),
          ],
        ).createShader(bounds),
    );
    final motif =
        Paint()
          ..color = gold.withValues(alpha: dark ? .16 : .20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7;
    final sides =
        Path()
          ..addRect(Rect.fromLTWH(0, 0, w * .21, h))
          ..addRect(Rect.fromLTWH(w * .79, 0, w * .21, h));
    canvas.save();
    canvas.clipPath(sides);
    final step = 16.0 + chapter % 4;
    final count = 6 + (chapter % 3) * 2;
    for (double y = -2 + (chapter % 5).toDouble(); y < h + 10; y += step) {
      for (double x = -4; x < w + 10; x += step) {
        final rosette = Path();
        for (var i = 0; i < count * 2; i++) {
          final angle = i * math.pi / count;
          final radii = i.isEven ? step * .53 : step * .29;
          final dx = x + math.cos(angle) * radii;
          final dy = y + math.sin(angle) * radii;
          if (i == 0) {
            rosette.moveTo(dx, dy);
          } else {
            rosette.lineTo(dx, dy);
          }
        }
        canvas.drawPath(rosette..close(), motif);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QuietSurahCover old) =>
      old.chapter != chapter || old.dark != dark;
}
