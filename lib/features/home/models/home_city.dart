import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Additional IN and PK coordinates: GeoNames cities15000, CC BY 4.0.
// https://download.geonames.org/export/dump/
const hindiPlaces = {
  'India': 'भारत',
  'Pakistan': 'पाकिस्तान',
  'Bangladesh': 'बांग्लादेश',
  'New Delhi': 'नई दिल्ली',
  'Mumbai': 'मुंबई',
  'Kolkata': 'कोलकाता',
  'Hyderabad': 'हैदराबाद',
  'Bengaluru': 'बेंगलुरु',
  'Ahmedabad': 'अहमदाबाद',
  'Chennai': 'चेन्नई',
  'Surat': 'सूरत',
  'Pune': 'पुणे',
  'Jaipur': 'जयपुर',
  'Kanpur': 'कानपुर',
  'Lucknow': 'लखनऊ',
  'Nagpur': 'नागपुर',
  'Indore': 'इंदौर',
  'Bhopal': 'भोपाल',
  'Patna': 'पटना',
  'Agra': 'आगरा',
  'Guwahati': 'गुवाहाटी',
  'Siliguri': 'सिलीगुड़ी',
  'Srinagar': 'श्रीनगर',
  'Amritsar': 'अमृतसर',
  'Ranchi': 'रांची',
  'Varanasi': 'वाराणसी',
  'Mysuru': 'मैसूर',
  'Kochi': 'कोच्चि',
  'Dhaka': 'ढाका',
  'Saudi Arabia': 'सऊदी अरब',
  'Makkah': 'मक्का',
  'Madinah': 'मदीना',
};
const arabicPlaces = {
  'India': 'الهند',
  'Pakistan': 'باكستان',
  'Bangladesh': 'بنغلاديش',
  'Dhaka': 'دكا',
  'Saudi Arabia': 'السعودية',
  'Makkah': 'مكة المكرمة',
  'Madinah': 'المدينة المنورة',
  'Riyadh': 'الرياض',
  'Jeddah': 'جدة',
  'Dammam': 'الدمام',
  'United Arab Emirates': 'الإمارات العربية المتحدة',
  'Dubai': 'دبي',
  'Abu Dhabi': 'أبو ظبي',
  'Sharjah': 'الشارقة',
  'Oman': 'عُمان',
  'Muscat': 'مسقط',
  'Egypt': 'مصر',
  'Cairo': 'القاهرة',
  'Alexandria': 'الإسكندرية',
  'Qatar': 'قطر',
  'Doha': 'الدوحة',
  'Sudan': 'السودان',
  'Khartoum': 'الخرطوم',
};
const urduPlaces = <String, String>{
  'India': 'بھارت',
  'Pakistan': 'پاکستان',
  'Bangladesh': 'بنگلہ دیش',
  'Dhaka': 'ڈھاکہ',
  'New Delhi': 'نئی دہلی',
  'Kolkata': 'کولکاتا',
  'Mumbai': 'ممبئی',
  'Hyderabad': 'حیدرآباد',
  'Bengaluru': 'بنگلورو',
  'Karachi': 'کراچی',
  'Lahore': 'لاہور',
  'Islamabad': 'اسلام آباد',
  'Peshawar': 'پشاور',
  'Ahmedabad': 'احمد آباد',
  'Chennai': 'چنئی',
  'Surat': 'سورت',
  'Pune': 'پونے',
  'Jaipur': 'جے پور',
  'Kanpur': 'کانپور',
  'Lucknow': 'لکھنؤ',
  'Nagpur': 'ناگپور',
  'Indore': 'اندور',
  'Bhopal': 'بھوپال',
  'Patna': 'پٹنہ',
  'Agra': 'آگرہ',
  'Guwahati': 'گوہاٹی',
  'Siliguri': 'سلی گوڑی',
  'Srinagar': 'سرینگر',
  'Amritsar': 'امرتسر',
  'Ranchi': 'رانچی',
  'Varanasi': 'وارانسی',
  'Mysuru': 'میسور',
  'Kochi': 'کوچی',
  'Faisalabad': 'فیصل آباد',
  'Rawalpindi': 'راولپنڈی',
  'Gujranwala': 'گوجرانوالہ',
  'Multan': 'ملتان',
  'Quetta': 'کوئٹہ',
  'Sargodha': 'سرگودھا',
  'Sialkot': 'سیالکوٹ',
  'Bahawalpur': 'بہاولپور',
  'Muzaffarabad': 'مظفرآباد',
  'Gujrat': 'گجرات',
  'Sukkur': 'سکھر',
  'Sahiwal': 'ساہیوال',
  'Okara': 'اوکاڑہ',
  'Rahim Yar Khan': 'رحیم یار خان',
  'Kasur': 'قصور',
  'Dera Ghazi Khan': 'ڈیرہ غازی خان',
  'Dera Ismail Khan': 'ڈیرہ اسماعیل خان',
  'Bannu': 'بنوں',
  'Abbottabad': 'ایبٹ آباد',
};

class HomeCity {
  final String id;
  final String nameBn;
  final String nameEn;
  final double lat;
  final double lng;
  final String countryCode;
  final String? timeZone;
  final String? parentDistrictId;

  const HomeCity({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.lat,
    required this.lng,
    this.countryCode = 'BD',
    this.timeZone,
    this.parentDistrictId,
  });

  factory HomeCity.fromJson(
    Map<String, dynamic> json, {
    String countryCode = 'BD',
  }) => HomeCity(
    id: json['id'] as String,
    nameBn: json['name_bn'] as String,
    nameEn: json['name_en'] as String,
    lat: (json['lat'] as num).toDouble(),
    lng: (json['lng'] as num).toDouble(),
    countryCode: countryCode,
    timeZone: json['timezone'] as String?,
  );

  String name(String lang) =>
      lang == 'bn'
          ? nameBn
          : lang == 'hi'
          ? hindiPlaces[nameEn] ?? nameEn
          : lang == 'ar'
          ? arabicPlaces[nameEn] ?? nameEn
          : lang == 'ur'
          ? urduPlaces[nameEn] ?? nameEn
          : nameEn;
}

class PrayerCountry {
  final String code;
  final String nameBn;
  final String nameEn;
  final List<HomeCity> cities;

  const PrayerCountry(this.code, this.nameBn, this.nameEn, this.cities);

  String name(String lang) =>
      lang == 'bn'
          ? nameBn
          : lang == 'hi'
          ? hindiPlaces[nameEn] ?? nameEn
          : lang == 'ar'
          ? arabicPlaces[nameEn] ?? nameEn
          : lang == 'ur'
          ? urduPlaces[nameEn] ?? nameEn
          : nameEn;
}

List<PrayerCountry>? _cachedCountries;

Future<List<PrayerCountry>> loadPrayerCountries() async {
  final cached = _cachedCountries;
  if (cached != null) return cached;
  final raw = await rootBundle.loadString('assets/data/cities_bd.json');
  final districts = (jsonDecode(raw) as List)
      .cast<Map<String, dynamic>>()
      .map(HomeCity.fromJson)
      .toList(growable: false);
  if (districts.isEmpty) throw const FormatException('No Bangladesh districts');
  final global = await rootBundle.loadString(
    'assets/data/cities_international.json',
  );
  return _cachedCountries = List.unmodifiable([
    PrayerCountry(
      'BD',
      'বাংলাদেশ',
      'Bangladesh',
      List.unmodifiable([
        ...districts,
        // Supplemental town reference point; see GeoNames credit in README.
        const HomeCity(
          id: 'mirzapur_tangail',
          nameBn: 'মির্জাপুর, টাঙ্গাইল',
          nameEn: 'Mirzapur, Tangail',
          parentDistrictId: 'tangail',
          lat: 24.10287,
          lng: 90.09841,
        ),
      ]),
    ),
    for (final country
        in (jsonDecode(global) as List).cast<Map<String, dynamic>>())
      PrayerCountry(
        country['code'] as String,
        country['name_bn'] as String,
        country['name_en'] as String,
        (country['cities'] as List)
            .cast<Map<String, dynamic>>()
            .map(
              (city) => HomeCity.fromJson(
                city,
                countryCode: country['code'] as String,
              ),
            )
            .toList(growable: false),
      ),
  ]);
}

final prayerCountriesProvider = FutureProvider<List<PrayerCountry>>(
  (ref) => loadPrayerCountries(),
);

final homeCitiesProvider = FutureProvider<List<HomeCity>>((ref) async {
  final countries = await ref.watch(prayerCountriesProvider.future);
  return countries.expand((country) => country.cities).toList(growable: false);
});
