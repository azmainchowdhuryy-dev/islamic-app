import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

/// Computed Hijri dates are estimates, not a local moon-sighting announcement.
class HijriMoonSightingNote extends StatelessWidget {
  const HijriMoonSightingNote({super.key, required this.bengali});

  final bool bengali;

  @override
  Widget build(BuildContext context) => NooriText(
    bengali
        ? 'স্থানীয় চাঁদ দেখার ওপর হিজরি তারিখ নির্ভর করে।'
        : 'Hijri dates depend on local moon sighting.',
    style: const TextStyle(
      color: Color(0xFFE1D3B0),
      fontSize: 11,
      fontWeight: FontWeight.w500,
    ),
  );
}
