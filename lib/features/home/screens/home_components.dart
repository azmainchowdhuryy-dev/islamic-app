part of 'home_screen.dart';

const _dateStyle = TextStyle(
  color: AppColors.primaryText,
  fontSize: 12,
  height: 1.25,
);
const _goldText = TextStyle(
  color: Color(0xFFFFD878),
  fontWeight: FontWeight.w800,
);

BoxDecoration _goldFrame({required double radius}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: const Color(0xFFAF8A43)),
  gradient: const LinearGradient(
    colors: [Color(0xFF14513D), Color(0xFF072E23)],
  ),
);

BoxDecoration _highlightPrayer() => _goldFrame(radius: 12).copyWith(
  border: Border.all(color: const Color(0xFFFFD56B), width: 1.2),
  gradient: const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF207757), Color(0xFF093627), Color(0xFF196445)],
  ),
  boxShadow: const [BoxShadow(color: Color(0x60FFCB43), blurRadius: 6)],
);

class _HomeSectionSurface extends StatelessWidget {
  const _HomeSectionSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0x72CAA55C), width: .85),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF124234), Color(0xFF0A3127), Color(0xFF08291F)],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x5802140F),
          blurRadius: 9,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: child,
    ),
  );
}

class _HomeDateLine extends StatelessWidget {
  const _HomeDateLine({
    required this.icon,
    required this.label,
    required this.labelKey,
  });

  final IconData icon;
  final String label;
  final Key labelKey;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 11, color: const Color(0xFFFFE9B4)),
      const SizedBox(width: 5),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: FittedBox(
            alignment: Alignment.centerLeft,
            fit: BoxFit.scaleDown,
            child: NooriText(label, key: labelKey, style: _dateStyle),
          ),
        ),
      ),
    ],
  );
}

/// The live prayer card uses phase-independent line slots. Every slide has
/// the same bounds at a given text scale, even with no subtitle or a long
/// translated prayer name. Keep text accessible instead of hard-coding a
/// height for the whole card.
class _HomePrayerHeroText extends StatelessWidget {
  const _HomePrayerHeroText({
    required this.status,
    required this.prayer,
    required this.time,
    required this.clock,
    required this.timeZone,
    required this.target,
    required this.strings,
    this.detail,
    this.remainingLabel,
  });

  final String status;
  final String prayer;
  final String time;
  final ValueListenable<DateTime> clock;
  final String? timeZone;
  final DateTime target;
  final AppStrings strings;
  final String? detail;
  final String? remainingLabel;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final statusHeight = scaler.scale(12) * 1.5;
    final nameHeight = scaler.scale(17) * 1.4 + 6;
    final timeHeight = scaler.scale(15) * 1.45;
    final durationHeight = scaler.scale(23) * 1.4;

    Widget line(double height, Widget child) => SizedBox(
      height: height,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: child,
        ),
      ),
    );

    final statusText = NooriText(
      status,
      key: const Key('next_prayer_remaining_label'),
      style: _dateStyle,
    );
    final prayerBadge = Container(
      decoration: _goldFrame(radius: 15),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: NooriText(
        prayer,
        key: const Key('next_prayer_name'),
        style: _goldText.copyWith(fontSize: 17),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 9, 14, 9),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackHeading =
              constraints.maxWidth < 255 || scaler.scale(17) > 22;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stackHeading) ...[
                line(statusHeight, statusText),
                const SizedBox(height: 2),
                line(nameHeight, prayerBadge),
              ] else
                line(
                  nameHeight,
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      statusText,
                      const SizedBox(width: 5),
                      prayerBadge,
                    ],
                  ),
                ),
              const SizedBox(height: 3),
              line(
                timeHeight,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: Color(0xFFEFCB77),
                    ),
                    const SizedBox(width: 5),
                    NooriText(
                      time,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: 146,
                  height: 3,
                  child:
                      remainingLabel == null
                          ? null
                          : const Divider(height: 3, color: Color(0x9AFFD878)),
                ),
              ),
              if (detail ?? remainingLabel case final String label)
                line(statusHeight, NooriText(label, style: _dateStyle))
              else
                SizedBox(height: statusHeight),
              const SizedBox(height: 3),
              line(
                durationHeight,
                SizedBox(
                  width: scaler.scale(23) * 6.3,
                  child: ValueListenableBuilder<DateTime>(
                    valueListenable: clock,
                    builder:
                        (_, instant, _) => NooriText(
                          _HomeScreenState._countdown(
                            target.difference(prayerClock(instant, timeZone)),
                            strings,
                          ),
                          key: const Key('next_prayer_countdown'),
                          style: _goldText.copyWith(
                            fontSize: 23,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// This line belongs to the schedule, independent of the rotating countdown.
/// At large text sizes the prayer and time wrap together to a second line.
class _PrayerScheduleHeading extends StatelessWidget {
  const _PrayerScheduleHeading({
    required this.title,
    required this.label,
    required this.upcoming,
  });

  final String title;
  final String label;
  final String upcoming;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        NooriText(
          title,
          style: const TextStyle(
            color: AppColors.primaryText,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        MergeSemantics(
          child: LayoutBuilder(
            builder: (context, box) {
              final scale = MediaQuery.textScalerOf(context).scale(12);
              final name = NooriText(
                label,
                style: _dateStyle.copyWith(color: const Color(0xFFC0DCD0)),
              );
              final time = NooriText(
                upcoming,
                key: const Key('home_upcoming_prayer_time'),
                style: _goldText.copyWith(fontSize: 12, height: 1.3),
              );
              // Keep both lines stable even when Fajr gains a tomorrow label.
              if (box.maxWidth < 18 * scale) {
                Widget line(Widget text) => SizedBox(
                  height: scale * 1.55,
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: text,
                  ),
                );
                return Column(
                  key: const Key('home_pinned_next'),
                  mainAxisSize: MainAxisSize.min,
                  children: [line(name), line(time)],
                );
              }
              return Wrap(
                key: const Key('home_pinned_next'),
                spacing: 6,
                runSpacing: 2,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [name, time],
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _HomePrayerPagination extends StatelessWidget {
  const _HomePrayerPagination({
    required this.page,
    required this.pageCount,
    required this.lang,
  });

  final int page;
  final int pageCount;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final current = localizeDigits(page + 1, lang);
    final total = localizeDigits(pageCount, lang);
    return Semantics(
      key: const Key('home_prayer_pagination'),
      label:
          lang == 'bn'
              ? 'সময় গণনা: ${total}টির মধ্যে $current'
              : 'Prayer countdown: $current of $total',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 2, 0, 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < pageCount; i++)
              AnimatedContainer(
                key: ValueKey('home_prayer_page_$i'),
                duration:
                    MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 230),
                width: i == page ? 13 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color:
                      i == page
                          ? const Color(0xFFFFD878)
                          : const Color(0xFF3B876B),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HomeInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HomeInfoChip({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final stack =
        MediaQuery.sizeOf(context).width < 348 ||
        MediaQuery.textScalerOf(context).scale(12) >= 14 ||
        Localizations.localeOf(context).languageCode == 'ur';
    final name = FittedBox(
      fit: BoxFit.scaleDown,
      child: NooriText(
        label,
        style: const TextStyle(
          color: Color(0xffc8e0d3),
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    final time = FittedBox(
      fit: BoxFit.scaleDown,
      child: NooriText(
        value,
        style: const TextStyle(
          color: AppColors.primaryText,
          fontSize: 12,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      constraints: const BoxConstraints(minHeight: 38),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF176047), Color(0xFF073927)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 22, color: const Color(0xFFFFD878)),
          const SizedBox(width: 5),
          if (stack)
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [name, time],
              ),
            )
          else ...[
            Flexible(child: name),
            const SizedBox(width: 4),
            Flexible(child: time),
          ],
        ],
      ),
    );
  }
}

class _HomeTrackerCard extends StatelessWidget {
  final String title, detail;
  final IconData icon;
  final Color accent;
  final int done, total;
  final VoidCallback onTap;

  const _HomeTrackerCard({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    required this.accent,
    required this.done,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(17);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .13),
                      border: Border.all(color: accent.withValues(alpha: .36)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: accent, size: 21),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded, color: accent, size: 16),
                ],
              ),
              const SizedBox(height: 8),
              NooriText(
                title,
                style: const TextStyle(
                  color: Color(0xFFFFF6DF),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              NooriText(
                detail,
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 9),
              ExcludeSemantics(
                child: Row(
                  children: List.generate(
                    total,
                    (index) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == total - 1 ? 0 : 3,
                        ),
                        child: AnimatedContainer(
                          duration:
                              MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                          height: 5,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color:
                                index < done
                                    ? accent
                                    : accent.withValues(alpha: .19),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Gold-thread angular flourish, kept out of the date row layout.
class _HomeWeekdayPlaque extends CustomPainter {
  const _HomeWeekdayPlaque();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w < 24 || h < 20) return;
    final path =
        Path()
          ..moveTo(w / 2, 2)
          ..quadraticBezierTo(w * .61, 7, w * .70, 6)
          ..quadraticBezierTo(w * .80, 5, w * .83, h * .23)
          ..quadraticBezierTo(w * .92, h * .24, w * .92, h * .40)
          ..lineTo(w - 2, h * .50)
          ..lineTo(w * .92, h * .60)
          ..quadraticBezierTo(w * .92, h * .76, w * .83, h * .77)
          ..quadraticBezierTo(w * .80, h - 5, w * .70, h - 6)
          ..quadraticBezierTo(w * .61, h - 7, w / 2, h - 2)
          ..quadraticBezierTo(w * .39, h - 7, w * .30, h - 6)
          ..quadraticBezierTo(w * .20, h - 5, w * .17, h * .77)
          ..quadraticBezierTo(w * .08, h * .76, w * .08, h * .60)
          ..lineTo(2, h * .50)
          ..lineTo(w * .08, h * .40)
          ..quadraticBezierTo(w * .08, h * .24, w * .17, h * .23)
          ..quadraticBezierTo(w * .20, 5, w * .30, 6)
          ..quadraticBezierTo(w * .39, 7, w / 2, 2)
          ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x7DFFD776)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF206E4B), Color(0xFF053928), Color(0xFF0D4D32)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFEDAA), Color(0xFFD6A343), Color(0xFFFFEA98)],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (final y in [h * .20, h * .80]) {
      final center = Offset(w / 2, y);
      final ornament =
          Path()
            ..moveTo(center.dx, y - 1.9)
            ..lineTo(center.dx + 3.4, y)
            ..lineTo(center.dx, y + 1.9)
            ..lineTo(center.dx - 3.4, y)
            ..close();
      final gold = Paint()..color = const Color(0xB0F5D183);
      canvas.drawPath(ornament, gold);
      canvas.drawCircle(center.translate(-7, 0), .7, gold);
      canvas.drawCircle(center.translate(7, 0), .7, gold);
    }
  }

  @override
  bool shouldRepaint(covariant _HomeWeekdayPlaque oldDelegate) => false;
}

// Three columns remain available in both normal and Easy Mode. On smaller
// screens and at larger fonts the icon sits above the label.
bool homeFeatureStacked(BuildContext context, bool easy) =>
    easy ||
    MediaQuery.sizeOf(context).width < 440 ||
    MediaQuery.textScalerOf(context).scale(12) >= 14;

class _HomeCircleFeature extends StatelessWidget {
  const _HomeCircleFeature({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
    required this.stacked,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(9);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: const Color(0xFF3C956D)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF237A53), Color(0xFF11583A), Color(0xFF052C24)],
            stops: [0, .49, 1],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const IgnorePointer(
                child: CustomPaint(painter: _HomeFeatureHighlight()),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Flex(
                  direction: stacked ? Axis.vertical : Axis.horizontal,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ExcludeSemantics(child: _HomeFeatureIcon(icon)),
                    SizedBox(width: stacked ? 0 : 8, height: stacked ? 5 : 0),
                    Flexible(
                      child: NooriText(
                        title,
                        textAlign: stacked ? TextAlign.center : TextAlign.start,
                        maxLines: stacked ? 3 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: _dateStyle.copyWith(
                          color: const Color(0xFFFFF3D8),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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

class _HomeFeatureIcon extends StatelessWidget {
  const _HomeFeatureIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    if (icon == Icons.fingerprint) {
      return const CustomPaint(
        size: Size.square(21),
        painter: _HomeBeadMotif(),
      );
    }
    if (icon == Icons.favorite_outline) {
      return const SizedBox(
        width: 23,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: NooriText(
            'الله',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: Color(0xFFFFDA80),
              fontWeight: FontWeight.w800,
              fontSize: 20,
              height: 1.05,
              shadows: [
                Shadow(
                  color: Color(0x70000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback:
          (bounds) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF0AD), Color(0xFFFFCF66), Color(0xFFE1AA40)],
          ).createShader(bounds),
      child: Icon(icon, color: Colors.white, size: 21),
    );
  }
}

class _HomeBeadMotif extends CustomPainter {
  const _HomeBeadMotif();
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .45);
    final paint = Paint()..color = const Color(0xFFFFD36B);
    for (var i = 0; i < 15; i++) {
      final a = (i / 15) * math.pi * 2;
      canvas.drawCircle(
        center + Offset(math.cos(a) * 7.3, math.sin(a) * 7.3),
        1.3,
        paint,
      );
    }
    canvas.drawCircle(center.translate(0, 9.4), 1.55, paint);
    canvas.drawCircle(center.translate(0, 11.3), .85, paint);
  }

  @override
  bool shouldRepaint(covariant _HomeBeadMotif oldDelegate) => false;
}

class _HomeFeatureHighlight extends CustomPainter {
  const _HomeFeatureHighlight();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    if (w < 20) return;
    final bounds = Offset.zero & size;
    final light =
        Paint()
          ..strokeWidth = .9
          ..shader = const LinearGradient(
            colors: [Color(0x00FFE1A0), Color(0x88FAD886), Color(0x00FFE1A0)],
          ).createShader(bounds);
    canvas.drawLine(const Offset(8, 1), Offset(w - 8, 1), light);
    final star = Path();
    final center = Offset(w - 14, size.height / 2);
    for (var i = 0; i < 16; i++) {
      final a = math.pi * i / 8;
      final radius = i.isEven ? 11.0 : 6.4;
      final point = center + Offset(math.cos(a) * radius, math.sin(a) * radius);
      if (i == 0) {
        star.moveTo(point.dx, point.dy);
      } else {
        star.lineTo(point.dx, point.dy);
      }
    }
    star.close();
    canvas.drawPath(
      star,
      Paint()
        ..color = const Color(0x22B5E7BF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7,
    );
  }

  @override
  bool shouldRepaint(covariant _HomeFeatureHighlight oldDelegate) => false;
}
