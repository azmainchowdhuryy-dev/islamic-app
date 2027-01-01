import '../../../core/localization/noori_labels.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../models/home_city.dart';
import '../services/prayer_calculator.dart';

Future<HomeCity?> pickPrayerLocation(
  BuildContext context, {
  required String language,
  String? selectedCityId,
  Future<bool> Function(BuildContext, HomeCity, String)? beforeConfirm,
}) => Navigator.of(context).push<HomeCity>(
  MaterialPageRoute(
    builder:
        (context) => Directionality(
          textDirection: TextDirection.ltr,
          child: PrayerLocationScreen(
            language: language,
            selectedCityId: selectedCityId,
            beforeConfirm: beforeConfirm,
          ),
        ),
  ),
);

class PrayerLocationScreen extends ConsumerStatefulWidget {
  final String language;
  final String? selectedCityId;
  final Future<bool> Function(BuildContext, HomeCity, String)? beforeConfirm;
  const PrayerLocationScreen({
    super.key,
    required this.language,
    this.selectedCityId,
    this.beforeConfirm,
  });

  @override
  ConsumerState<PrayerLocationScreen> createState() =>
      _PrayerLocationScreenState();
}

class _PrayerLocationScreenState extends ConsumerState<PrayerLocationScreen> {
  PrayerCountry? _country;
  HomeCity? _city;
  final _search = TextEditingController();
  String _sMethod(String country) {
    final method = switch (suggestedPrayerCalculation(country)) {
      PrayerCalculation.karachi => 'Karachi',
      PrayerCalculation.ummAlQura => 'Umm al-Qura',
      PrayerCalculation.dubai => 'Dubai',
      PrayerCalculation.qatar => 'Qatar',
      PrayerCalculation.egyptian => 'Egyptian',
      PrayerCalculation.singapore => 'Singapore',
      PrayerCalculation.northAmerica => 'ISNA',
      PrayerCalculation.muslimWorldLeague => 'MWL',
    };
    return switch (widget.language) {
      'bn' => 'প্রস্তাবিত পদ্ধতি · $method',
      'ar' => 'المقترح · $method',
      'ur' => 'تجویز کردہ · $method',
      'hi' => 'सुझाव · $method',
      'fr' => 'Suggestion · $method',
      'ms' => 'Cadangan · $method',
      'tr' => 'Önerilen · $method',
      'id' => 'Disarankan · $method',
      _ => 'Suggested · $method',
    };
  }

  bool get _bn => widget.language == 'bn';
  String _s(String bn, String en) =>
      _bn
          ? bn
          : widget.language == 'hi'
          ? switch (en) {
            'Choose a district or area' => 'ज़िला या इलाका चुनें',
            'Choose a city' => 'शहर चुनें',
            'Prayer location' => 'नमाज़ का स्थान',
            'Choose a country' => 'देश चुनें',
            'Prayer times follow the location you select.' =>
              'नमाज़ का समय चुने हुए स्थान के अनुसार होगा।',
            'Search in Bangla or English' => 'देश या शहर खोजें',
            'List unavailable. Try again.' =>
              'सूची उपलब्ध नहीं है। फिर कोशिश करें।',
            'No matches' => 'कोई नतीजा नहीं',
            'Continue' => 'आगे बढ़ें',
            _ =>
              'नमाज़ का समय ${_city?.name("hi") ?? ""} के स्थानीय समय के अनुसार होगा।',
          }
          : widget.language == 'ar'
          ? switch (en) {
            'Choose a district or area' => 'اختر المنطقة',
            'Choose a city' => 'اختر المدينة',
            'Prayer location' => 'موقع الصلاة',
            'Choose a country' => 'اختر البلد',
            'Prayer times follow the location you select.' =>
              'تُحسب مواقيت الصلاة حسب الموقع المحدد.',
            'Search in Bangla or English' => 'ابحث عن بلد أو مدينة',
            'List unavailable. Try again.' => 'القائمة غير متاحة. حاول مجددًا.',
            'No matches' => 'لا توجد نتائج',
            'Continue' => 'متابعة',
            _ =>
              'تُعرض مواقيت الصلاة بالتوقيت المحلي في ${_city?.name("ar") ?? ""}.',
          }
          : widget.language != 'ur'
          ? extraLabel(widget.language, en)
          : switch (en) {
            'Choose a district or area' => 'ضلع یا علاقہ منتخب کریں',
            'Choose a city' => 'شہر منتخب کریں',
            'Prayer location' => 'نماز کا مقام',
            'Choose a country' => 'ملک منتخب کریں',
            'Prayer times follow the location you select.' =>
              'نماز کے اوقات منتخب مقام کے مطابق ہوں گے۔',
            'Search in Bangla or English' => 'ملک یا شہر تلاش کریں',
            'List unavailable. Try again.' =>
              'فہرست دستیاب نہیں۔ دوبارہ کوشش کریں۔',
            'No matches' => 'کوئی نتیجہ نہیں ملا',
            'Continue' => 'آگے بڑھیں',
            _ =>
              'نماز کے اوقات ${_city?.name("ur") ?? ""} کے مقامی وقت کے مطابق ہوں گے۔',
          };

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(String bn, String en, [String code = '']) {
    final query = _search.text.trim().toLowerCase();
    return (hindiPlaces[en]?.contains(query) ?? false) ||
        (arabicPlaces[en]?.contains(query) ?? false) ||
        (urduPlaces[en]?.contains(query) ?? false) ||
        bn.toLowerCase().contains(query) ||
        en.toLowerCase().contains(query) ||
        code.toLowerCase().contains(query) ||
        (code == 'US' && 'usa'.contains(query)) ||
        (code == 'GB' && 'uk'.contains(query)) ||
        (code == 'AE' && 'uae'.contains(query));
  }

  @override
  Widget build(BuildContext context) {
    final countries = ref.watch(prayerCountriesProvider);
    const gold = Color(0xfff1d294);
    const ivory = Color(0xfff2f7f4);
    final country = _country;
    final city = _city;
    final compact = MediaQuery.sizeOf(context).height < 560;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final secondTitle =
        country?.code == 'BD'
            ? _s('জেলা বা এলাকা বেছে নাও', 'Choose a district or area')
            : _s('শহর বেছে নাও', 'Choose a city');
    return Scaffold(
      backgroundColor: const Color(0xff082a21),
      appBar: AppBar(
        backgroundColor: const Color(0xff082a21),
        foregroundColor: ivory,
        title: UiCaption(_s('নামাজের লোকেশন', 'Prayer location')),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (!typing)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [Color(0xff1a5540), Color(0xff10382e)],
                    ),
                    border: Border.all(color: const Color(0xff6b6946)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!compact) const Icon(Icons.public, color: gold),
                      if (!compact) const SizedBox(height: 8),
                      UiCaption(
                        country == null
                            ? _s('দেশ বেছে নাও', 'Choose a country')
                            : secondTitle,
                        style: const TextStyle(
                          color: gold,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (country != null)
                        TextButton.icon(
                          key: const Key('prayer_change_country'),
                          onPressed:
                              () => setState(() {
                                _country = null;
                                _city = null;
                                _search.clear();
                              }),
                          icon: const Icon(Icons.swap_horiz, color: gold),
                          label: NooriText(
                            country.name(widget.language),
                            style: const TextStyle(color: ivory),
                          ),
                        )
                      else if (!compact) ...[
                        const SizedBox(height: 5),
                        UiCaption(
                          _s(
                            'ওয়াক্ত দেখাবে তোমার বেছে নেওয়া এলাকার সময় অনুযায়ী।',
                            'Prayer times follow the location you select.',
                          ),
                          style: const TextStyle(color: ivory),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                textDirection: writingDirection(widget.language),
                key: const Key('prayer_location_search'),
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: ivory),
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search, color: gold),
                  hintText: _s(
                    'বাংলা বা ইংরেজিতে খুঁজুন',
                    'Search in Bangla or English',
                  ),
                  hintStyle: const TextStyle(color: Color(0xffc0d8ce)),
                  filled: true,
                  fillColor: const Color(0xff143a30),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: countries.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error:
                    (_, _) => Center(
                      child: TextButton(
                        onPressed:
                            () => ref.invalidate(prayerCountriesProvider),
                        child: UiCaption(
                          _s(
                            'তালিকা পাওয়া যায়নি। আবার চেষ্টা করো।',
                            'List unavailable. Try again.',
                          ),
                          style: const TextStyle(color: gold),
                        ),
                      ),
                    ),
                data: (all) {
                  final rows = <Widget>[
                    if (country == null)
                      for (final item in all.where(
                        (item) => _matches(item.nameBn, item.nameEn, item.code),
                      ))
                        _tile(
                          key: Key('prayer_country_${item.code}'),
                          icon: Icons.flag_outlined,
                          title: item.name(widget.language),
                          subtitle: _bn ? item.nameEn : null,
                          onTap:
                              () => setState(() {
                                _country = item;
                                _city = null;
                                _search.clear();
                              }),
                        )
                    else
                      for (final item in country.cities.where(
                        (item) => _matches(item.nameBn, item.nameEn),
                      ))
                        _tile(
                          key: Key('prayer_city_${item.id}'),
                          icon: Icons.location_city,
                          title: item.name(widget.language),
                          subtitle: _bn ? item.nameEn : null,
                          selected:
                              city?.id == item.id ||
                              (city == null &&
                                  widget.selectedCityId == item.id),
                          onTap: () {
                            FocusScope.of(context).unfocus();
                            setState(() => _city = item);
                          },
                        ),
                  ];
                  return rows.isEmpty
                      ? Center(
                        child: UiCaption(
                          _s('কোনো ফল পাওয়া যায়নি', 'No matches'),
                          style: const TextStyle(color: ivory),
                        ),
                      )
                      : ListView(
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        padding: const EdgeInsets.fromLTRB(16, 3, 16, 8),
                        children: rows,
                      );
                },
              ),
            ),
            if (country != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (city != null && !compact) ...[
                      NooriText(
                        _s(
                          'নামাজের স্থানীয় সময় দেখাবে: ${city.name(widget.language)}।',
                          'Prayer times will use local time in ${city.name(widget.language)}.',
                        ),
                        style: const TextStyle(color: ivory),
                      ),
                      NooriText(
                        '${city.timeZone ?? "Asia/Dhaka"} · ${_sMethod(city.countryCode)}',
                        style: const TextStyle(color: gold, fontSize: 12),
                      ),
                      if (!compact) const SizedBox(height: 8),
                    ],
                    FilledButton(
                      key: const Key('prayer_location_confirm'),
                      style: FilledButton.styleFrom(
                        backgroundColor: gold,
                        foregroundColor: const Color(0xff082a21),
                      ),
                      onPressed:
                          city == null
                              ? null
                              : () async {
                                final confirm = widget.beforeConfirm;
                                if (confirm != null &&
                                    !await confirm(
                                      context,
                                      city,
                                      _s('চালিয়ে যান', 'Continue'),
                                    )) {
                                  return;
                                }
                                if (context.mounted) {
                                  Navigator.pop(context, city);
                                }
                              },
                      child: NooriText(_s('চালিয়ে যান', 'Continue')),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _tile({
    required Key key,
    required IconData icon,
    required String title,
    String? subtitle,
    bool selected = false,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 3),
    child: Material(
      color: selected ? const Color(0xff245b46) : const Color(0xff103b30),
      borderRadius: BorderRadius.circular(15),
      child: ListTile(
        key: key,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        leading: Icon(icon, color: const Color(0xfff1d294)),
        title: UiCaption(
          title,
          style: const TextStyle(
            color: Color(0xfff2f7f4),
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle:
            subtitle == null
                ? null
                : UiCaption(
                  subtitle,
                  style: const TextStyle(color: Color(0xffc0d8ce)),
                ),
        trailing: Icon(
          selected ? Icons.check_circle : Icons.chevron_right,
          color: const Color(0xfff1d294),
        ),
        onTap: onTap,
      ),
    ),
  );
}
