import 'package:material_ui/material_ui.dart';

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

PreferredSizeWidget noorAppBar({
  required String title,
  List<Widget>? actions,
}) => AppBar(
  backgroundColor: noorEmerald,
  foregroundColor: noorGold,
  surfaceTintColor: Colors.transparent,
  title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
  flexibleSpace: ClipRect(
    child: Image.asset(
      'assets/images/noor_emerald_mosque.webp',
      fit: BoxFit.cover,
      alignment: Alignment.centerRight,
      excludeFromSemantics: true,
    ),
  ),
  actions: actions,
);
