import 'package:material_ui/material_ui.dart';

import 'islamic_logo_widget.dart';

class NooriLaunch extends StatelessWidget {
  const NooriLaunch({super.key});

  @override
  Widget build(BuildContext context) => const Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: Color(0xff092c22),
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              IslamicAppLogo(size: 128),
              SizedBox(height: 12),
              Text(
                'Noori',
                style: TextStyle(
                  inherit: false,
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: Color(0xfff1d294),
                  decoration: TextDecoration.none,
                ),
              ),
              SizedBox(height: 6),
              Text(
                'Quran and Prayer Times',
                textAlign: TextAlign.center,
                style: TextStyle(
                  inherit: false,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xffe4d6b0),
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
