import 'package:material_ui/material_ui.dart';
import 'noor_emerald_style.dart';

const seasonEdge = Color(0xffdab56b);
const seasonAccent = Color(0xff956821);
const seasonRadius = BorderRadius.all(Radius.circular(20));

Color seasonInk(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light ? noorEmerald : noorGold;

BoxDecoration seasonSurface({
  bool paper = false,
  bool mosque = false,
}) => BoxDecoration(
  borderRadius: seasonRadius,
  gradient: LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors:
        paper
            ? const [Color(0xfffffdf6), Color(0xfff5f6e9)]
            : const [Color(0xff175b44), Color(0xff093e30), Color(0xff062e24)],
  ),
  image:
      mosque
          ? const DecorationImage(
            image: AssetImage('assets/images/noor_emerald_mosque.webp'),
            alignment: Alignment.topRight,
            fit: BoxFit.cover,
            opacity: .19,
          )
          : null,
  border: Border.all(
    color: paper ? const Color(0xffc2a46b) : seasonEdge,
    width: 1.35,
  ),
  boxShadow: const [
    BoxShadow(color: Color(0x16041912), offset: Offset(0, 4), blurRadius: 10),
  ],
);

class NoorSeasonPanel extends StatelessWidget {
  const NoorSeasonPanel({
    super.key,
    required this.child,
    this.margin = const EdgeInsets.symmetric(vertical: 6),
    this.padding = EdgeInsets.zero,
    this.featured = false,
  });
  final Widget child;
  final EdgeInsets margin, padding;
  final bool featured;
  @override
  Widget build(BuildContext context) {
    final paper = !featured && Theme.of(context).brightness == Brightness.light;
    final ink = paper ? noorEmerald : noorIvory;
    final accent = paper ? seasonAccent : noorGold;
    return Container(
      margin: margin,
      decoration: seasonSurface(paper: paper, mosque: featured),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: ListTileTheme.merge(
          textColor: ink,
          iconColor: accent,
          child: DefaultTextStyle.merge(
            style: TextStyle(color: ink),
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

const seasonPill = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(14)),
);
const seasonLine = BorderSide(color: Color(0xffbc9e60));
