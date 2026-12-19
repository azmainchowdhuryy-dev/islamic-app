import 'package:material_ui/material_ui.dart';

TextDirection writingDirection(String language) =>
    language == 'ar' || language == 'ur' ? TextDirection.rtl : TextDirection.ltr;

/// Scope bidi to the paragraph. Rows, icons and routes retain their positions.
class NooriText extends Text {
  const NooriText(
    super.data, {
    super.key,
    super.style,
    super.strutStyle,
    super.textAlign,
    super.textDirection,
    super.locale,
    super.softWrap,
    super.overflow,
    super.textScaler,
    super.maxLines,
    super.semanticsLabel,
    super.textWidthBasis,
    super.textHeightBehavior,
    super.selectionColor,
  });

  static final _arabic = RegExp(r'[\u0620-\u064a\u066e-\u06d3\u0750-\u077f]');

  @override
  Widget build(BuildContext context) {
    if (textDirection != null || !_arabic.hasMatch(data!)) {
      return super.build(context);
    }
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Builder(builder: (inner) => super.build(inner)),
    );
  }
}
