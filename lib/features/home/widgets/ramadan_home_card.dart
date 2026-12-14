import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../ramadan/widgets/ramadan_dashboard_widgets.dart';

/// Ramadan home banner with a lightweight, animated vector illustration.
class RamadanHomeCard extends StatefulWidget {
  const RamadanHomeCard({
    super.key,
    required this.day,
    required this.language,
    required this.suhoorTime,
    required this.iftarTime,
    required this.onTap,
    this.isRamadan = true,
    this.cityName,
    this.onLocationTap,
    this.countdownLabel,
    this.countdownValue,
    this.showFastingGuideLabel = false,
  });

  final int day;
  final String language;
  final String suhoorTime;
  final String iftarTime;
  final VoidCallback onTap;
  final bool isRamadan;
  final String? cityName;
  final VoidCallback? onLocationTap;
  final String? countdownLabel;
  final Widget? countdownValue;
  final bool showFastingGuideLabel;

  @override
  State<RamadanHomeCard> createState() => _RamadanHomeCardState();
}

class _RamadanHomeCardState extends State<RamadanHomeCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 3600),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bn = widget.language == 'bn';
    final day = bn ? _toBengaliDigits(widget.day) : widget.day.toString();
    final borderRadius = BorderRadius.circular(26);
    return Container(
      key: const Key('home_ramadan_frame'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        color: const Color(0xFF0B3B36),
        boxShadow: const [
          BoxShadow(
            color: Color(0x22061310),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: borderRadius,
        border: Border.all(color: const Color(0xFFDAB56B), width: 1.6),
      ),
      child: Material(
        color: const Color(0xFF0B3B36),
        child: InkWell(
          key: const Key('home_ramadan_card'),
          onTap: widget.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 232),
            child: AnimatedBuilder(
              animation: _controller,
              builder:
                  (context, child) => Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _RamadanBackdropPainter(
                            glow: _controller.value,
                          ),
                        ),
                      ),
                      child!,
                    ],
                  ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0x33F4D58D),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                    color: const Color(0x66F4D58D),
                                  ),
                                ),
                                child: Text(
                                  bn ? 'রমজান মোবারক' : 'RAMADAN MUBARAK',
                                  style: const TextStyle(
                                    color: Color(0xFFFFE8B0),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 9),
                              Text(
                                bn ? 'রমজানের আমল' : 'Ramadan deeds',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                widget.isRamadan
                                    ? (bn
                                        ? 'আজ ${day}তম রোজা'
                                        : 'Day $day of Ramadan')
                                    : (bn
                                        ? 'রমজানের প্রস্তুতি ও আমল'
                                        : 'Prepare for Ramadan'),
                                style: const TextStyle(
                                  color: Color(0xFFD6E8DF),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        _RamadanMoon(day: widget.isRamadan ? widget.day : 1),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Color(0xFFFFE8B0),
                          size: 18,
                        ),
                      ],
                    ),
                    if (widget.countdownValue != null ||
                        (widget.cityName != null &&
                            widget.onLocationTap != null)) ...[
                      const SizedBox(height: 15),
                      RamadanStatusPanel(
                        key: const Key('home_ramadan_status_panel'),
                        label: widget.countdownLabel,
                        value: widget.countdownValue,
                        location:
                            widget.cityName != null &&
                                    widget.onLocationTap != null
                                ? RamadanLocationChip(
                                  key: const Key(
                                    'ramadan_card_location_picker',
                                  ),
                                  cityName: widget.cityName!,
                                  onTap: widget.onLocationTap!,
                                )
                                : null,
                      ),
                    ],
                    const SizedBox(height: 12),
                    RamadanMealTimes(
                      suhoorTitle:
                          widget.isRamadan
                              ? (bn ? 'সেহরির শেষ' : 'Suhoor ends')
                              : (bn ? 'ফজর' : 'Fajr'),
                      suhoorTime: widget.suhoorTime,
                      suhoorNote:
                          widget.isRamadan
                              ? (bn ? 'ফজরের ওয়াক্ত শুরু' : 'Fajr begins')
                              : null,
                      iftarTitle:
                          widget.isRamadan
                              ? (bn ? 'ইফতার' : 'Iftar')
                              : (bn ? 'মাগরিব' : 'Maghrib'),
                      iftarTime: widget.iftarTime,
                      iftarNote:
                          widget.isRamadan
                              ? (bn ? 'মাগরিবের ওয়াক্ত শুরু' : 'Maghrib begins')
                              : null,
                    ),
                    if (widget.showFastingGuideLabel) ...[
                      const SizedBox(height: 13),
                      Text(
                        bn ? 'রোজা সম্পর্কে জানুন' : 'Learn about fasting',
                        key: const Key('home_ramadan_fasting_guide_label'),
                        style: const TextStyle(
                          color: Color(0xFFFFE8B0),
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _toBengaliDigits(int value) {
    const digits = '০১২৩৪৫৬৭৮৯';
    return value.toString().split('').map((digit) {
      return digits[int.parse(digit)];
    }).join();
  }
}

/// A decorative month-progress illustration, not an astronomical moon phase.
class _RamadanMoon extends StatelessWidget {
  const _RamadanMoon({required this.day});

  final int day;

  @override
  Widget build(BuildContext context) {
    final progress = (day.clamp(1, 30) - 1) / 29;
    // Reserve the full space so the title and the countdown never shift.
    return ExcludeSemantics(
      child: SizedBox(
        width: 90,
        height: 90,
        child: Stack(
          alignment: Alignment.center,
          children: [
            const Positioned(
              top: 9,
              right: 5,
              child: Icon(
                Icons.auto_awesome,
                color: Color(0xFFF4D58D),
                size: 13,
              ),
            ),
            const Positioned(
              bottom: 12,
              left: 3,
              child: Icon(
                Icons.auto_awesome,
                color: Color(0xBFF4D58D),
                size: 10,
              ),
            ),
            SizedBox.square(
              key: const Key('home_ramadan_moon'),
              dimension: 78,
              child: CustomPaint(painter: _RamadanMoonPainter(progress)),
            ),
          ],
        ),
      ),
    );
  }
}

class _RamadanMoonPainter extends CustomPainter {
  const _RamadanMoonPainter(this.progress);

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.shortestSide / 2;
    final center = size.center(Offset.zero);
    final circle = Rect.fromCircle(center: center, radius: radius);
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x36F4D58D), Color(0x05F4D58D)],
        ).createShader(circle),
    );
    // Both outlines use the same tips. Only the horizontal curvature of
    // the inner arc changes, revealing more gold inside the fixed disc.
    final innerCurve = Rect.fromCenter(
      center: center,
      width: circle.width * (.88 - .52 * progress),
      height: circle.height,
    );
    final crescent =
        Path()
          ..arcTo(circle, -math.pi / 2, -math.pi, true)
          ..arcTo(innerCurve, math.pi / 2, math.pi, false)
          ..close();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-math.pi / 12);
    canvas.translate(-center.dx, -center.dy);
    canvas.drawPath(
      crescent,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF4CD), Color(0xFFF4CD75), Color(0xFFC99843)],
        ).createShader(circle),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RamadanMoonPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _RamadanBackdropPainter extends CustomPainter {
  const _RamadanBackdropPainter({required this.glow});

  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final gold = const Color(0xFFF4D58D);

    final background =
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B3B36), Color(0xFF10534A), Color(0xFF092C2A)],
          ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, background);

    final starPaint = Paint()..color = const Color(0xFFDDEBDD);
    const stars = <Offset>[
      Offset(.58, .12),
      Offset(.69, .10),
      Offset(.91, .12),
      Offset(.95, .31),
      Offset(.65, .34),
      Offset(.87, .43),
      Offset(.55, .43),
      Offset(.74, .51),
    ];
    for (var i = 0; i < stars.length; i++) {
      final point = Offset(stars[i].dx * width, stars[i].dy * height);
      canvas.drawCircle(point, i.isEven ? 1.5 : 1, starPaint);
    }

    final skylinePaint = Paint()..color = const Color(0xFF092D2A);
    final skyline =
        Path()
          ..moveTo(width * .43, height)
          ..lineTo(width * .43, height * .78)
          ..lineTo(width * .48, height * .78)
          ..lineTo(width * .48, height * .68)
          ..lineTo(width * .52, height * .68)
          ..lineTo(width * .52, height * .78)
          ..lineTo(width * .57, height * .78)
          ..lineTo(width * .57, height * .62)
          ..lineTo(width * .61, height * .62)
          ..lineTo(width * .61, height * .78)
          ..lineTo(width * .66, height * .78)
          ..lineTo(width * .66, height * .71)
          ..lineTo(width * .71, height * .71)
          ..lineTo(width * .71, height * .78)
          ..lineTo(width * .76, height * .78)
          ..lineTo(width * .76, height * .66)
          ..lineTo(width * .80, height * .66)
          ..lineTo(width * .80, height * .78)
          ..lineTo(width * .86, height * .78)
          ..lineTo(width * .86, height * .73)
          ..lineTo(width * .91, height * .73)
          ..lineTo(width * .91, height)
          ..close();
    canvas.drawPath(skyline, skylinePaint);

    final mosquePaint = Paint()..color = const Color(0xFF061F20);
    final mosque =
        Path()
          ..moveTo(width * .57, height)
          ..lineTo(width * .57, height * .75)
          ..lineTo(width * .63, height * .75)
          ..cubicTo(
            width * .63,
            height * .53,
            width * .77,
            height * .53,
            width * .77,
            height * .75,
          )
          ..lineTo(width * .87, height * .75)
          ..lineTo(width * .87, height)
          ..close();
    canvas.drawPath(mosque, mosquePaint);

    final dome =
        Path()
          ..moveTo(width * .65, height * .75)
          ..cubicTo(
            width * .65,
            height * .56,
            width * .75,
            height * .56,
            width * .75,
            height * .75,
          )
          ..close();
    canvas.drawPath(dome, Paint()..color = const Color(0xFF174B43));

    final minaretPaint = Paint()..color = const Color(0xFF061F20);
    for (final x in [width * .55, width * .86]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, height * .48, width * .025, height * .52),
          const Radius.circular(3),
        ),
        minaretPaint,
      );
      canvas.drawCircle(
        Offset(x + width * .0125, height * .47),
        width * .018,
        minaretPaint,
      );
      canvas.drawLine(
        Offset(x + width * .0125, height * .45),
        Offset(x + width * .0125, height * .40),
        Paint()
          ..color = gold
          ..strokeWidth = 1.2,
      );
    }

    final lanternPaint =
        Paint()
          ..color = gold.withValues(alpha: .70 + glow * .20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.1;
    for (final x in [width * .91, width * .48]) {
      final top = height * .20 + (1 - glow) * 2;
      canvas.drawLine(Offset(x, 0), Offset(x, top), lanternPaint);
      final lantern =
          Path()
            ..moveTo(x - 5, top)
            ..lineTo(x + 5, top)
            ..lineTo(x + 4, top + 12)
            ..lineTo(x, top + 17)
            ..lineTo(x - 4, top + 12)
            ..close();
      canvas.drawPath(lantern, lanternPaint);
      canvas.drawCircle(
        Offset(x, top + 8),
        8 + glow * 2,
        Paint()
          ..color = gold.withValues(alpha: .08 + glow * .07)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
    }

    final foreground =
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [
              const Color(0xFF0B3B36).withValues(alpha: .98),
              const Color(0xFF0B3B36).withValues(alpha: .82),
              Colors.transparent,
            ],
            stops: const [0, .54, 1],
          ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, foreground);
  }

  @override
  bool shouldRepaint(covariant _RamadanBackdropPainter oldDelegate) {
    return oldDelegate.glow != glow;
  }
}

class RamadanCalendarHomeTile extends StatelessWidget {
  const RamadanCalendarHomeTile({
    super.key,
    required this.language,
    required this.onTap,
  });

  final String language;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bn = language == 'bn';
    return Material(
      type: MaterialType.transparency,
      borderRadius: BorderRadius.circular(19),
      clipBehavior: Clip.antiAlias,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: const Color(0xB5D7AD62)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF164D40), Color(0xFF0B3028)],
          ),
        ),
        child: InkWell(
          key: const Key('home_ramadan_calendar_card'),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 14),
            child: Row(
              children: [
                Container(
                  width: 49,
                  height: 49,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0x99F4D58D)),
                    color: const Color(0x33F4D58D),
                  ),
                  child: const Icon(
                    Icons.calendar_month_rounded,
                    color: Color(0xFFFFE5A8),
                    size: 26,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        bn ? 'রমজানের ক্যালেন্ডার' : 'Ramadan Calendar',
                        style: const TextStyle(
                          color: Color(0xFFFFEDBD),
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        bn
                            ? 'দিনভিত্তিক সেহরি ও ইফতারের সময়সূচি'
                            : 'Daily Suhoor and Iftar timetable',
                        style: const TextStyle(
                          color: Color(0xFFD3E7DA),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(
                    color: Color(0x26F4D58D),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFFFE5A8),
                    size: 20,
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
