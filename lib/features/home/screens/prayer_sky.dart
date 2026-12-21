part of 'home_screen.dart';

enum _PrayerSky { dawn, day, afternoon, dusk, night }

class _MaghribMosqueArtwork extends StatelessWidget {
  const _MaghribMosqueArtwork(this.sky);
  final _PrayerSky sky;

  @override
  Widget build(BuildContext context) {
    final photo = Image.asset(
      'assets/images/noori_lake_sunset.webp',
      key: const Key('prayer_scene_mosque'),
      fit: BoxFit.contain,
      excludeFromSemantics: true,
    );
    final light = switch (sky) {
      _PrayerSky.dusk => null,
      _PrayerSky.dawn => const ColorFilter.matrix([
        .67,
        0,
        0,
        0,
        9,
        0,
        .78,
        0,
        0,
        11,
        0,
        .14,
        .91,
        0,
        21,
        0,
        0,
        0,
        1,
        0,
      ]),
      _PrayerSky.day => const ColorFilter.matrix([
        .48,
        .38,
        .06,
        0,
        14,
        .04,
        .97,
        .08,
        0,
        13,
        .01,
        .34,
        .82,
        0,
        22,
        0,
        0,
        0,
        1,
        0,
      ]),
      _PrayerSky.afternoon => const ColorFilter.matrix([
        .86,
        .12,
        0,
        0,
        8,
        .06,
        .94,
        0,
        0,
        6,
        0,
        .14,
        .74,
        0,
        8,
        0,
        0,
        0,
        1,
        0,
      ]),
      _PrayerSky.night => const ColorFilter.matrix([
        .32,
        0,
        0,
        0,
        0,
        0,
        .44,
        0,
        0,
        2,
        .03,
        .08,
        .61,
        0,
        11,
        0,
        0,
        0,
        1,
        0,
      ]),
    };
    return ColoredBox(
      color: const Color(0xFF061E17),
      child: FittedBox(
        fit: BoxFit.contain,
        alignment: Alignment.centerRight,
        child: SizedBox(
          width: 1536,
          height: 864,
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback:
                (bounds) => const LinearGradient(
                  colors: [Color(0x00000000), Color(0xFF000000)],
                  stops: [0, .31],
                ).createShader(bounds),
            child: CustomPaint(
              foregroundPainter: _PrayerSkyPainter(sky),
              child:
                  light == null
                      ? photo
                      : ColorFiltered(colorFilter: light, child: photo),
            ),
          ),
        ),
      ),
    );
  }
}

class _PrayerSkyPainter extends CustomPainter {
  const _PrayerSkyPainter(this.sky);
  final _PrayerSky sky;

  @override
  void paint(Canvas canvas, Size size) {
    if (sky == _PrayerSky.dusk) {
      // The 1536 × 864 photo has open sky just left of the first minaret.
      const sun = Offset(700, 438);
      final skyBounds = Rect.fromLTWH(0, 0, size.width, 465);
      canvas.drawRect(
        skyBounds,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0x00FF3222), Color(0x49EE3024), Color(0x00FF3222)],
            stops: [0, .74, 1],
          ).createShader(skyBounds),
      );
      // Follow the ridge in the original lake image so the sun sets behind it.
      canvas.save();
      canvas.clipPath(
        Path()
          ..moveTo(580, 300)
          ..lineTo(820, 300)
          ..lineTo(820, 445)
          ..lineTo(730, 452)
          ..quadraticBezierTo(708, 442, 690, 447)
          ..lineTo(670, 453)
          ..lineTo(580, 445)
          ..close(),
      );
      final glow = Rect.fromCircle(center: sun, radius: 106);
      canvas.drawOval(
        glow,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xDFFF6D42), Color(0x00FF4A24)],
          ).createShader(glow),
      );
      final disc = Rect.fromCircle(center: sun, radius: 33);
      canvas.drawOval(
        disc,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFA45E), Color(0xFFFF482F), Color(0xFFE73322)],
          ).createShader(disc),
      );
      canvas.restore();
      return;
    }
    final night = sky == _PrayerSky.night;
    final tint = switch (sky) {
      _PrayerSky.dawn => const Color(0x88404988),
      _PrayerSky.day => const Color(0xD348B8FA),
      _PrayerSky.afternoon => const Color(0x927FC8E8),
      _ => const Color(0xEB06163C),
    };
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint, tint.withAlpha(0)],
          stops: const [.09, .54],
        ).createShader(Offset.zero & size),
    );
    final center = switch (sky) {
      _PrayerSky.day => const Offset(802, 122),
      _PrayerSky.afternoon => const Offset(808, 268),
      _PrayerSky.dawn => const Offset(810, 389),
      _ => const Offset(800, 158),
    };
    final color = night ? const Color(0xFFE9F6FF) : const Color(0xFFFFF3C4);
    final afternoon = sky == _PrayerSky.afternoon;
    final halo = Rect.fromCircle(
      center: center,
      radius:
          night
              ? 98
              : afternoon
              ? 122
              : 146,
    );
    canvas.drawOval(
      halo,
      Paint()
        ..shader = RadialGradient(
          colors: [
            color.withAlpha(
              night
                  ? 42
                  : afternoon
                  ? 135
                  : 219,
            ),
            color.withAlpha(0),
          ],
        ).createShader(halo),
    );
    final disc =
        Path()
          ..addOval(Rect.fromCircle(center: center, radius: night ? 30 : 37));
    canvas.drawPath(
      night
          ? Path.combine(
            PathOperation.difference,
            disc,
            Path()..addOval(
              Rect.fromCircle(
                center: center + const Offset(12, -8),
                radius: 28,
              ),
            ),
          )
          : disc,
      Paint()
        ..color = color.withAlpha(
          night
              ? 155
              : afternoon
              ? 192
              : 255,
        ),
    );
  }

  @override
  bool shouldRepaint(_PrayerSkyPainter oldDelegate) => oldDelegate.sky != sky;
}
