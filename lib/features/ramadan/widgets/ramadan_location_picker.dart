import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/localization/bn_digits.dart';
import '../../../shared/widgets/noor_emerald_style.dart';

class RamadanLocationPicker<T> extends StatefulWidget {
  const RamadanLocationPicker({
    super.key,
    required this.title,
    required this.searchText,
    required this.bengali,
    required this.choices,
    required this.localizedName,
    required this.englishName,
    this.districtName,
    this.districtOnly,
    this.current,
  });

  final String title, searchText;
  final bool bengali;
  final List<T> choices;
  final String Function(T) localizedName, englishName;
  final String? districtName;
  final T? districtOnly, current;

  @override
  State<RamadanLocationPicker<T>> createState() =>
      _RamadanLocationPickerState<T>();
}

class _RamadanLocationPickerState<T> extends State<RamadanLocationPicker<T>> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final bn = widget.bengali;
    final light = Theme.of(context).brightness == Brightness.light;
    final tone = light ? const Color(0xFF1C4F3A) : const Color(0xFFE5F1DF);
    final muted = light ? const Color(0xFF4B675B) : const Color(0xFFB9D0C3);
    final accent = light ? const Color(0xFF745722) : noorGold;
    final surface = light ? const Color(0xFFF8FBF2) : const Color(0xFF0A3428);
    final stroke = light ? const Color(0xFFD9CAA3) : const Color(0xFF8F7847);
    final selectedFill =
        light ? const Color(0xFFEBF4DF) : const Color(0xFF164E3A);
    final tileFill = light ? const Color(0xFFFFFFFF) : const Color(0xFF0F3D2F);
    final options = widget.choices
        .where(
          (option) =>
              widget.localizedName(option).toLowerCase().contains(_query) ||
              widget.englishName(option).toLowerCase().contains(_query),
        )
        .toList(growable: false);
    final count = localizeDigits(
      options.where((option) => option != widget.districtOnly).length,
      bn ? 'bn' : 'en',
    );
    final badge =
        widget.districtName ?? (bn ? 'রমজান কর্নার' : 'RAMADAN CORNER');

    return Dialog(
      key: const Key('ramadan_location_picker'),
      backgroundColor: surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: stroke),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 460,
          maxHeight: MediaQuery.sizeOf(context).height * .81,
        ),
        child: ListView.builder(
          key: const Key('ramadan_picker_scroll'),
          padding: EdgeInsets.zero,
          shrinkWrap: true,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          itemCount: 2 + (options.isEmpty ? 1 : options.length),
          itemBuilder: (context, index) {
            if (index == 0) {
              return DecoratedBox(
                decoration: const BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/images/noor_emerald_mosque.webp'),
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                    colorFilter: ColorFilter.mode(
                      Color(0x58072B20),
                      BlendMode.srcOver,
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(15, 13, 8, 15),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: const Color(0xC0144B39),
                          border: Border.all(color: const Color(0xAAF6D27C)),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(
                          Icons.location_on_outlined,
                          color: noorGold,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NooriText(
                              badge,
                              style: const TextStyle(
                                color: Color(0xFFDDDFC5),
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 3),
                            NooriText(
                              widget.title,
                              style: const TextStyle(
                                color: noorGold,
                                fontWeight: FontWeight.w900,
                                fontSize: 21,
                              ),
                            ),
                            const SizedBox(height: 4),
                            NooriText(
                              bn
                                  ? 'সেহরি ও ইফতারের সময়ের জন্য'
                                  : 'For your Suhoor and Iftar times',
                              style: const TextStyle(
                                color: noorIvory,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        key: const Key('ramadan_location_close'),
                        tooltip: bn ? 'বন্ধ করুন' : 'Close',
                        color: noorIvory,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                ),
              );
            }
            if (index == 1) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(13, 13, 13, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                  textDirection: writingDirection(Localizations.localeOf(context).languageCode),
                      key: const Key('ramadan_location_search'),
                      style: TextStyle(color: tone),
                      decoration: InputDecoration(
                        isDense: true,
                        filled: true,
                        fillColor: tileFill,
                        prefixIcon: Icon(Icons.search_rounded, color: accent),
                        hintText: widget.searchText,
                        hintStyle: TextStyle(color: muted),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(color: stroke),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(15),
                          borderSide: BorderSide(color: accent, width: 1.5),
                        ),
                      ),
                      onChanged:
                          (value) => setState(
                            () => _query = value.trim().toLowerCase(),
                          ),
                    ),
                    const SizedBox(height: 10),
                    NooriText(
                      bn
                          ? '$count${widget.districtName == null ? 'টি জেলা' : 'টি উপজেলা'}'
                          : '$count ${widget.districtName == null ? 'districts' : 'upazilas'}',
                      style: TextStyle(
                        color: muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }
            if (options.isEmpty) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
                child: NooriText(
                  bn
                      ? 'কোনো লোকেশন মেলেনি। অন্য বানানে চেষ্টা করো।'
                      : 'No locations matched. Try a different spelling.',
                  style: TextStyle(color: muted),
                ),
              );
            }

            final option = options[index - 2];
            final selected = option == widget.current;
            final districtOnly = option == widget.districtOnly;
            final secondary =
                districtOnly
                    ? (bn
                        ? 'জেলা কেন্দ্রের সময় দেখাবে'
                        : 'Use the district centre’s times')
                    : (bn ? widget.englishName(option) : '');
            final radius = BorderRadius.circular(14);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                13,
                0,
                13,
                index == options.length + 1 ? 14 : 6,
              ),
              child: Semantics(
                selected: selected,
                child: Material(
                  color: selected ? selectedFill : tileFill,
                  shape: RoundedRectangleBorder(
                    borderRadius: radius,
                    side: BorderSide(
                      color: selected ? accent : stroke.withValues(alpha: .55),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => Navigator.of(context).pop(option),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 9,
                      ),
                      child: Row(
                        children: [
                          Container(
                            height: 34,
                            width: 34,
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              districtOnly
                                  ? Icons.map_outlined
                                  : Icons.location_on_outlined,
                              color: accent,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                NooriText(
                                  widget.localizedName(option),
                                  style: TextStyle(
                                    color: tone,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                if (secondary.isNotEmpty)
                                  NooriText(
                                    secondary,
                                    style: TextStyle(
                                      color: muted,
                                      fontSize: 11,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          Icon(
                            selected
                                ? Icons.check_circle_rounded
                                : Icons.chevron_right_rounded,
                            key:
                                selected
                                    ? const Key('ramadan_location_selected')
                                    : null,
                            color: accent,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
