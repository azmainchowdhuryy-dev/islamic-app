import '../../core/localization/noori_labels.dart';
import 'package:material_ui/material_ui.dart';

TextDirection writingDirection(String language) =>
    language == 'ar' || language == 'ur'
        ? TextDirection.rtl
        : TextDirection.ltr;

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

/// Opt in only for interface labels. Keep personal data and religious texts
/// in NooriText, in the language of their original source.
class UiCaption extends NooriText {
  const UiCaption(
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
  @override
  Widget build(BuildContext context) {
    final lang = Localizations.maybeLocaleOf(context)?.languageCode;
    if (lang == null || !extensionLocales.contains(lang))
      return super.build(context);
    final caption = localizedCaption(lang, data!);
    if (caption == data) return super.build(context);
    return NooriText(
      caption,
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}

final _ramadanDay = RegExp(r'^Day ([1-9]|[12][0-9]|30) of Ramadan$');
final _captionParts = RegExp(
  r"\b(?:Monday|Tuesday|Wednesday|Thursday|Friday|Saturday|Sunday|Jan(?:uary)?|Feb(?:ruary)?|Mar(?:ch)?|Apr(?:il)?|May|Jun(?:e)?|Jul(?:y)?|Aug(?:ust)?|Sep(?:tember)?|Oct(?:ober)?|Nov(?:ember)?|Dec(?:ember)?|Favourites|Showing|Sleep timer|Next Ramadan|Surah|Ayah|Makki|Madani|Last viewed|Confirmed ayahs|Listened|full surahs|prayers|remaining|days|duas|topics|tools|sections|surahs|ayahs)\b",
);
String localizedCaption(String lang, String label) {
  final day = _ramadanDay.firstMatch(label)?[1];
  if (day != null) {
    return switch (lang) {
      'id' => 'Hari ke-$day Ramadan',
      'ms' => 'Hari ke-$day Ramadan',
      'tr' => 'Ramazan’ın $day. günü',
      'fr' => 'Jour $day du ramadan',
      _ => label,
    };
  }
  final exact = extraLabel(lang, label);
  if (exact != label ||
      label.length > 100 ||
      !RegExp(r'\d|^Surah ').hasMatch(label))
    return exact;
  return label.replaceAllMapped(_captionParts, (m) => extraLabel(lang, m[0]!));
}
