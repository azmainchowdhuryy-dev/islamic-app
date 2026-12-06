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
  toolbarHeight: 68,
  title: Row(
    children: [
      ClipOval(
        child: Image.asset(
          'assets/images/noor_gold_header_logo.webp',
          width: 41,
          height: 41,
          fit: BoxFit.cover,
          excludeFromSemantics: true,
        ),
      ),
      const SizedBox(width: 9),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Noor',
              style: TextStyle(
                color: noorGold,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              title,
              style: const TextStyle(
                color: noorIvory,
                fontSize: 20,
                fontWeight: FontWeight.w800,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    ],
  ),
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
