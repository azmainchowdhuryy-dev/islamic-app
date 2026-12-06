import 'package:material_ui/material_ui.dart';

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
    this.countdownText,
    this.fastingDone = false,
    this.onFastingChanged,
  });

  final int day;
  final String language;
  final String suhoorTime;
  final String iftarTime;
  final VoidCallback onTap;
  final bool isRamadan;
  final String? cityName;
  final VoidCallback? onLocationTap;
  final String? countdownText;
  final bool fastingDone;
  final VoidCallback? onFastingChanged;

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
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Material(
        color: const Color(0xFF0B3B36),
        child: InkWell(
          key: const Key('home_ramadan_card'),
          onTap: widget.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 188),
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
                padding: const EdgeInsets.fromLTRB(17, 15, 15, 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x33F4D58D),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: const Color(0x66F4D58D)),
                          ),
                          child: Text(
                            bn ? 'রমজান মোবারক' : 'RAMADAN MUBARAK',
                            style: const TextStyle(
                              color: Color(0xFFFFE8B0),
                              fontSize: 10,
                              letterSpacing: .7,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const Spacer(),
                        if (widget.cityName != null &&
                            widget.onLocationTap != null)
                          InkWell(
                            key: const Key('ramadan_card_location_picker'),
                            borderRadius: BorderRadius.circular(16),
                            onTap: widget.onLocationTap,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 5,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.location_on_outlined,
                                    color: Color(0xFFFFE8B0),
                                    size: 18,
                                  ),
                                  const SizedBox(width: 3),
                                  ConstrainedBox(
                                    constraints: const BoxConstraints(
                                      maxWidth: 104,
                                    ),
                                    child: Text(
                                      widget.cityName!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const Icon(
                                    Icons.expand_more_rounded,
                                    color: Color(0xFFFFE8B0),
                                    size: 19,
                                  ),
                                ],
                              ),
                            ),
                          )
                        else
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Color(0xFFFFE8B0),
                            size: 19,
                          ),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      bn ? 'রমজানের আমল' : 'Ramadan deeds',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      widget.isRamadan
                          ? (bn ? 'আজ $dayতম রোজা' : 'Day $day of Ramadan')
                          : (bn
                              ? 'রমজানের প্রস্তুতি ও আমল'
                              : 'Prepare for Ramadan'),
                      style: const TextStyle(
                        color: Color(0xFFD6E8DF),
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (widget.countdownText case final String countdown) ...[
                      const SizedBox(height: 7),
                      Text(
                        countdown,
                        style: const TextStyle(
                          color: Color(0xFFFFE8B0),
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    if (widget.isRamadan && widget.onFastingChanged != null)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          key: const Key('home_fasting_toggle'),
                          style: TextButton.styleFrom(
                            foregroundColor: const Color(0xFFFFE8B0),
                          ),
                          onPressed: widget.onFastingChanged,
                          icon: Icon(
                            widget.fastingDone
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                          ),
                          label: Text(
                            widget.fastingDone
                                ? (bn ? 'রোজা সম্পন্ন' : 'Fast completed')
                                : (bn
                                    ? 'রোজা সম্পন্ন হিসেবে রাখুন'
                                    : 'Mark fast completed'),
                          ),
                        ),
                      ),
                    Row(
                      children: [
                        _RamadanTimeChip(
                          icon: Icons.nights_stay_rounded,
                          label:
                              widget.isRamadan
                                  ? (bn ? 'সেহরির শেষ' : 'Suhoor ends')
                                  : (bn ? 'ফজর' : 'Fajr'),
                          time: widget.suhoorTime,
                        ),
                        const SizedBox(width: 9),
                        _RamadanTimeChip(
                          icon: Icons.wb_twilight_rounded,
                          label:
                              widget.isRamadan
                                  ? (bn ? 'ইফতার' : 'Iftar')
                                  : (bn ? 'মাগরিব' : 'Maghrib'),
                          time: widget.iftarTime,
                        ),
                      ],
                    ),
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

class _RamadanTimeChip extends StatelessWidget {
  const _RamadanTimeChip({
    required this.icon,
    required this.label,
    required this.time,
  });

  final IconData icon;
  final String label;
  final String time;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: const Color(0x3320312D),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x447CC1A9)),
        ),
        child: Row(
          children: [
            Icon(icon, color: const Color(0xFFF4D58D), size: 17),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFFC5DAD0),
                      fontSize: 9,
                    ),
                  ),
                  Text(
                    time,
                    maxLines: 1,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RamadanBackdropPainter extends CustomPainter {
  const _RamadanBackdropPainter({required this.glow});

  final double glow;

  @override
  void paint(Canvas canvas, Size size) {
    final width = size.width;
    final height = size.height;
    final gold = const Color(0xFFF4D58D);
    final ivory = const Color(0xFFFFE9B8);

    final background =
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0B3B36), Color(0xFF10534A), Color(0xFF092C2A)],
          ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, background);

    final moonCenter = Offset(width * .79, height * .25);
    final moonGlow =
        Paint()
          ..shader = RadialGradient(
            colors: [
              gold.withValues(alpha: .20 + glow * .12),
              gold.withValues(alpha: .05),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCircle(center: moonCenter, radius: 43 + glow * 8),
          );
    canvas.drawCircle(moonCenter, 43 + glow * 8, moonGlow);

    final crescent =
        Path()
          ..fillType = PathFillType.evenOdd
          ..addOval(Rect.fromCircle(center: moonCenter, radius: 16))
          ..addOval(
            Rect.fromCircle(center: moonCenter.translate(7, -5), radius: 14),
          );
    canvas.drawPath(crescent, Paint()..color = ivory);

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
