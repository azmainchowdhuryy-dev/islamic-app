import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../core/navigation/navigation_provider.dart';
import 'islamic_logo_widget.dart';

const noorEmerald = Color(0xFF062E24);
const noorGold = Color(0xFFFFDA81);
const noorIvory = Color(0xFFFFF6E0);

BoxDecoration noorPanel({double radius = 16, bool selected = false}) =>
    BoxDecoration(
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: selected ? noorGold : const Color(0xFF4B9276)),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF175B44), Color(0xFF073525)],
      ),
    );

class NoorBrandLockup extends StatelessWidget {
  const NoorBrandLockup({super.key});

  @override
  Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    return Row(
      children: [
        const IslamicAppLogo(size: 45),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              NooriText(
                bn ? 'নূরী' : 'Noori',
                style: const TextStyle(
                  color: noorGold,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                  height: 1,
                ),
              ),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: NooriText(
                  bn ? 'কুরআন ও নামাজের সময়' : 'Quran & Prayer Times',
                  maxLines: 1,
                  style: const TextStyle(color: noorIvory, fontSize: 11),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

PreferredSizeWidget noorMasthead({
  Key? key,
  List<Widget>? actions,
  String? title,
  List<Widget>? titleActions,
}) {
  return AppBar(
    key: key,
    backgroundColor: const Color(0xFF052A20),
    foregroundColor: noorIvory,
    titleSpacing: 12,
    surfaceTintColor: Colors.transparent,
    toolbarHeight: 59,
    title: MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.12,
      child: const NoorBrandLockup(),
    ),
    flexibleSpace: const DecoratedBox(
      decoration: BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/noor_emerald_mosque.webp'),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
        ),
      ),
      child: SizedBox.expand(
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xEA05281F), Color(0x0905281F), Color(0xA005281F)],
              stops: [0, .65, 1],
            ),
          ),
        ),
      ),
    ),
    actions: actions,
    bottom:
        title == null
            ? null
            : PreferredSize(
              preferredSize: const Size.fromHeight(56),
              child: Row(
                children: [
                  if (titleActions != null)
                    SizedBox(width: 36.0 * titleActions.length),
                  Expanded(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(2, 2, 2, 7),
                        child: CustomPaint(
                          painter: const _NoorTitlePlaque(),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 33,
                              vertical: 9,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: NooriText(
                                title,
                                maxLines: 1,

                                style: const TextStyle(
                                  color: noorGold,
                                  fontSize: 21,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (titleActions != null)
                    IconTheme(
                      data: const IconThemeData(color: noorGold),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: titleActions,
                      ),
                    ),
                ],
              ),
            ),
  );
}

PreferredSizeWidget noorAppBar({
  String? title,
  List<Widget>? actions,
  VoidCallback? onSettings,
}) {
  return noorMasthead(
    title: title,
    titleActions: actions,
    actions: [
      Builder(
        builder: (context) {
          final scope =
              context
                  .dependOnInheritedWidgetOfExactType<
                    UncontrolledProviderScope
                  >();
          if (scope == null) return const SizedBox.shrink();
          return Consumer(
            builder: (context, ref, _) {
              final bn = Localizations.localeOf(context).languageCode == 'bn';
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: bn ? 'নোটিফিকেশন' : 'Notifications',
                    icon: const Icon(Icons.notifications_none_rounded),
                    onPressed: () {
                      ref.read(mainNavigationIndexProvider.notifier).state = 4;
                      ref.read(moreNotificationJumpProvider.notifier).state++;
                    },
                  ),
                  if (onSettings != null ||
                      ref.watch(mainNavigationIndexProvider) != 4)
                    IconButton(
                      tooltip: bn ? 'সেটিংস' : 'Settings',
                      icon: const Icon(Icons.settings_outlined),
                      onPressed:
                          onSettings ??
                          () =>
                              ref
                                  .read(mainNavigationIndexProvider.notifier)
                                  .state = 4,
                    ),
                ],
              );
            },
          );
        },
      ),
    ],
  );
}

class _NoorTitlePlaque extends CustomPainter {
  const _NoorTitlePlaque();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path =
        Path()
          ..moveTo(29, 2)
          ..lineTo(w - 29, 2)
          ..quadraticBezierTo(w - 15, 2, w - 15, h * .26)
          ..quadraticBezierTo(w - 15, h * .38, w - 2, h * .5)
          ..quadraticBezierTo(w - 15, h * .62, w - 15, h * .74)
          ..quadraticBezierTo(w - 15, h - 2, w - 29, h - 2)
          ..lineTo(29, h - 2)
          ..quadraticBezierTo(15, h - 2, 15, h * .74)
          ..quadraticBezierTo(15, h * .62, 2, h * .5)
          ..quadraticBezierTo(15, h * .38, 15, h * .26)
          ..quadraticBezierTo(15, 2, 29, 2)
          ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0xAAFFC84A)
        ..strokeWidth = 4
        ..style = PaintingStyle.stroke
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF146345), Color(0xFF062C20), Color(0xFF136845)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3
        ..color = noorGold,
    );
  }

  @override
  bool shouldRepaint(covariant _NoorTitlePlaque oldDelegate) => false;
}
