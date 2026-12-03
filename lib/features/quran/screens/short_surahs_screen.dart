import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;

import '../../../core/database/app_database.dart';
import '../../settings/services/quran_activity_tracker.dart';

class ShortSurahVerse {
  const ShortSurahVerse({
    required this.number,
    required this.arabic,
    required this.translation,
    required this.translationNotes,
    this.pronunciationBn,
    this.sourceSurahNumber,
    this.sourceSurahNameBn,
    this.sourceSurahNameAr,
  });

  final int number;
  final String arabic;
  final String translation;
  final String translationNotes;
  final String? pronunciationBn;
  final int? sourceSurahNumber;
  final String? sourceSurahNameBn;
  final String? sourceSurahNameAr;

  factory ShortSurahVerse.fromJson(Map<String, dynamic> json) {
    return ShortSurahVerse(
      number: json['number'] as int,
      arabic: json['arabic'] as String,
      translation: json['translation'] as String,
      translationNotes: json['translation_notes'] as String? ?? '',
      pronunciationBn: json['pronunciation_bn'] as String?,
      sourceSurahNumber: json['source_surah_number'] as int?,
      sourceSurahNameBn: json['source_surah_name_bn'] as String?,
      sourceSurahNameAr: json['source_surah_name_ar'] as String?,
    );
  }
}

class ShortSurah {
  const ShortSurah({
    required this.number,
    required this.nameBn,
    required this.nameAr,
    required this.ayahCount,
    required this.verses,
  });

  final int number;
  final String nameBn;
  final String nameAr;
  final int ayahCount;
  final List<ShortSurahVerse> verses;

  factory ShortSurah.fromJson(Map<String, dynamic> json) {
    final verses = (json['verses'] as List<dynamic>)
        .map((item) => ShortSurahVerse.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    if (verses.length != json['ayah_count'] ||
        verses.asMap().entries.any((entry) => entry.value.number != entry.key + 1)) {
      throw FormatException('Invalid ayah sequence for surah ${json['number']}');
    }
    return ShortSurah(
      number: json['number'] as int,
      nameBn: json['name_bn'] as String,
      nameAr: json['name_ar'] as String,
      ayahCount: json['ayah_count'] as int,
      verses: verses,
    );
  }

  Map<String, dynamic> toJson() => {
        'number': number,
        'name_bn': nameBn,
        'name_ar': nameAr,
        'ayah_count': ayahCount,
        'verses': verses.map((verse) => {
              'number': verse.number,
              'arabic': verse.arabic,
              'translation': verse.translation,
              'translation_notes': verse.translationNotes,
              if (verse.pronunciationBn != null)
                'pronunciation_bn': verse.pronunciationBn,
              if (verse.sourceSurahNumber != null)
                'source_surah_number': verse.sourceSurahNumber,
              if (verse.sourceSurahNameBn != null)
                'source_surah_name_bn': verse.sourceSurahNameBn,
              if (verse.sourceSurahNameAr != null)
                'source_surah_name_ar': verse.sourceSurahNameAr,
            }).toList(growable: false),
      };
}

class _LocalizedSurahNames {
  const _LocalizedSurahNames(this.arabic, this.bengali);
  final Map<String, dynamic> arabic;
  final Map<String, dynamic> bengali;
}

Future<_LocalizedSurahNames>? _localizedSurahNamesFuture;

Future<_LocalizedSurahNames> _loadLocalizedSurahNames() {
  return _localizedSurahNamesFuture ??= () async {
    final responses = await Future.wait([
      http.get(Uri.https('quranenc.com', '/api/v1/translations/sowar_names', {
        'iso_code': 'ar',
      })).timeout(const Duration(seconds: 20)),
      http.get(Uri.https('quranenc.com', '/api/v1/translations/sowar_names', {
        'iso_code': 'bn',
      })).timeout(const Duration(seconds: 20)),
    ]);
    if (responses.any((response) => response.statusCode != 200)) {
      throw HttpException('Could not load localized surah names.');
    }
    return _LocalizedSurahNames(
      jsonDecode(responses[0].body) as Map<String, dynamic>,
      jsonDecode(responses[1].body) as Map<String, dynamic>,
    );
  }().catchError((Object error) {
    _localizedSurahNamesFuture = null;
    throw error;
  });
}

Future<void> downloadAllSurahsForOffline({
  void Function(int completed, int total)? onProgress,
}) async {
  for (var index = 0; index < _allSurahs.length; index++) {
    await loadSurahByNumber(_allSurahs[index].number);
    onProgress?.call(index + 1, _allSurahs.length);
  }
}

Future<ShortSurah> loadSurahByNumber(int number) async {
  if (number < 1 || number > 114) {
    throw RangeError.range(number, 1, 114, 'number');
  }
  final local = await loadShortSurahs();
  for (final surah in local) {
    if (surah.number == number) return surah;
  }

  final cachedJson = await AppDatabase.instance.getCachedSurahJson(number);
  if (cachedJson != null) {
    try {
      final cached = jsonDecode(cachedJson) as Map<String, dynamic>;
      return ShortSurah.fromJson(cached);
    } on FormatException {
      // A damaged cache is replaced with a fresh, validated QuranEnc response.
    } on TypeError {
      // A damaged cache is replaced with a fresh, validated QuranEnc response.
    }
  }

  final uri = Uri.https(
    'quranenc.com',
    '/api/v1/translation/sura/bengali_zakaria/$number',
  );
  final response = await http.get(uri).timeout(const Duration(seconds: 25));
  if (response.statusCode != 200) {
    throw HttpException('QuranEnc returned HTTP ${response.statusCode}');
  }
  final decoded = jsonDecode(response.body) as Map<String, dynamic>;
  final rows = decoded['result'] as List<dynamic>;
  if (rows.isEmpty) throw const FormatException('QuranEnc returned no ayahs.');

  final verses = rows.map((item) {
    final row = item as Map<String, dynamic>;
    return ShortSurahVerse(
      number: int.parse(row['aya'].toString()),
      arabic: row['arabic_text'] as String? ?? '',
      translation: row['translation'] as String? ?? '',
      translationNotes: row['footnotes'] as String? ?? '',
    );
  }).toList(growable: false);

  if (verses.length != _allSurahs[number - 1].ayahCount ||
      verses.asMap().entries.any((entry) =>
          entry.value.number != entry.key + 1 ||
          entry.value.arabic.trim().isEmpty ||
          entry.value.translation.trim().isEmpty)) {
    throw FormatException('Incomplete or invalid QuranEnc data for surah $number.');
  }

  final localizedNames = await _loadLocalizedSurahNames();
  final arabicName = localizedNames.arabic[number.toString()] as String?;
  final bengaliName = localizedNames.bengali[number.toString()] as String?;
  if (arabicName == null || arabicName.trim().isEmpty ||
      bengaliName == null || bengaliName.trim().isEmpty) {
    throw FormatException('Localized name is missing for surah $number.');
  }

  final surah = ShortSurah(
    number: number,
    nameBn: bengaliName,
    nameAr: arabicName,
    ayahCount: verses.length,
    verses: verses,
  );
  await AppDatabase.instance.cacheSurahJson(number, surah.toJson());
  return surah;
}

Future<List<ShortSurah>> loadShortSurahs() async {
  final raw = await rootBundle.loadString('assets/data/short_surahs.json');
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  final surahs = (decoded['surahs'] as List<dynamic>)
      .map((item) => ShortSurah.fromJson(item as Map<String, dynamic>))
      .toList(growable: false);
  const expectedAyahCounts = <int, int>{
    1: 7,
    90: 20,
    91: 15,
    92: 21,
    93: 11,
    94: 8,
    95: 8,
    96: 19,
    97: 5,
    98: 8,
    99: 8,
    100: 11,
    101: 11,
    102: 8,
    103: 3,
    104: 9,
    105: 5,
    106: 4,
    107: 7,
    108: 3,
    109: 6,
    110: 3,
    111: 5,
    112: 4,
    113: 5,
    114: 6,
  };
  final expectedNumbers = expectedAyahCounts.keys.toList(growable: false);
  if (surahs.length != expectedNumbers.length) {
    throw const FormatException('Short surah dataset has an unexpected number of surahs.');
  }
  for (var index = 0; index < surahs.length; index++) {
    final surah = surahs[index];
    final expectedNumber = expectedNumbers[index];
    if (surah.number != expectedNumber ||
        surah.ayahCount != expectedAyahCounts[expectedNumber] ||
        surah.verses.any(
          (verse) => verse.arabic.trim().isEmpty || verse.translation.trim().isEmpty,
        )) {
      throw FormatException('Short surah dataset failed validation at surah $expectedNumber.');
    }
  }
  return surahs;
}

String? getVerifiedBengaliPronunciation(ShortSurahVerse verse) {
  final value = verse.pronunciationBn?.trim();
  return value == null || value.isEmpty ? null : value;
}

String buildAyahAudioUrl(int surahNumber, int ayahNumber) {
  final surah = surahNumber.toString().padLeft(3, '0');
  final ayah = ayahNumber.toString().padLeft(3, '0');
  return 'https://verses.quran.foundation/Alafasy/mp3/$surah$ayah.mp3';
}

String buildAyahShareText({
  required String surahName,
  required int ayahNumber,
  required String arabic,
  required String translation,
}) {
  return '$surahName | আয়াত ${toBengaliDigits(ayahNumber.toString())}\n'
      '$arabic\n\n'
      'বাংলা অর্থ: $translation\n\n'
      'অনুবাদ: ড. আবূ বকর মুহাম্মাদ যাকারিয়া, QuranEnc.com (সংস্করণ 1.1.1)\n'
      'সূত্র: Noor: Prayer Times & Dua';
}

String toBengaliDigits(String value) {
  const digits = <String>['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return value.replaceAllMapped(RegExp(r'[0-9]'), (match) {
    return digits[int.parse(match.group(0)!)];
  });
}

String buildShortTafsir(String note, {int maxLength = 220}) {
  final plainText = note
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (plainText.isEmpty) return '';
  if (plainText.length <= maxLength) return plainText;
  final excerpt = plainText.substring(0, maxLength);
  final sentenceEnd = excerpt.lastIndexOf('।');
  if (sentenceEnd >= maxLength ~/ 2) {
    return '${excerpt.substring(0, sentenceEnd + 1).trim()}';
  }
  final wordEnd = excerpt.lastIndexOf(' ');
  return '${excerpt.substring(0, wordEnd > 0 ? wordEnd : maxLength).trim()}';
}

List<TextSpan> buildTranslationNoteSpans(String note, TextStyle? baseStyle) {
  final spans = <TextSpan>[];
  final tagPattern = RegExp(r'<(/?)b>');
  var cursor = 0;
  var isBold = false;

  for (final match in tagPattern.allMatches(note)) {
    if (match.start > cursor) {
      spans.add(
        TextSpan(
          text: note.substring(cursor, match.start),
          style: isBold ? baseStyle?.copyWith(fontWeight: FontWeight.bold) : baseStyle,
        ),
      );
    }
    isBold = match.group(1) != '/';
    cursor = match.end;
  }

  if (cursor < note.length) {
    spans.add(
      TextSpan(
        text: note.substring(cursor),
        style: isBold ? baseStyle?.copyWith(fontWeight: FontWeight.bold) : baseStyle,
      ),
    );
  }
  return spans;
}

Uri buildQuranDivisionUri({
  required bool isJuz,
  required int number,
  int page = 1,
}) {
  final maximum = isJuz ? 30 : 604;
  if (number < 1 || number > maximum) {
    throw RangeError.range(number, 1, maximum, 'number');
  }
  if (page < 1 || page > 20) {
    throw RangeError.range(page, 1, 20, 'page');
  }
  final segment = isJuz ? 'juz' : 'page';
  return Uri.https(
    'api.quran.com',
    '/api/v4/verses/by_${segment}/$number',
    {'fields': 'chapter_id,verse_key', 'per_page': '50', 'page': '$page'},
  );
}

List<int> parseQuranVerseKey(String verseKey) {
  final parts = verseKey.split(':');
  if (parts.length != 2) {
    throw const FormatException('Invalid Quran verse key.');
  }
  final surah = int.tryParse(parts[0]);
  final ayah = int.tryParse(parts[1]);
  if (surah == null || ayah == null ||
      surah < 1 || surah > 114 || ayah < 1) {
    throw const FormatException('Invalid Quran verse key.');
  }
  return [surah, ayah];
}

class ShortSurahsScreen extends StatefulWidget {
  const ShortSurahsScreen({super.key});
  @override
  State<ShortSurahsScreen> createState() => _ShortSurahsScreenState();
}

enum _QuranBrowseTab { surah, juz, page }

class _SurahInfo {
  const _SurahInfo(this.number, this.name, this.ayahCount);
  final int number;
  final String name;
  final int ayahCount;
}

const List<_SurahInfo> _allSurahs = [
  _SurahInfo(1, 'Al-Fatihah', 7), _SurahInfo(2, 'Al-Baqarah', 286),
  _SurahInfo(3, 'Ali Imran', 200), _SurahInfo(4, 'An-Nisa', 176),
  _SurahInfo(5, 'Al-Maidah', 120), _SurahInfo(6, 'Al-Anam', 165),
  _SurahInfo(7, 'Al-Araf', 206), _SurahInfo(8, 'Al-Anfal', 75),
  _SurahInfo(9, 'At-Tawbah', 129), _SurahInfo(10, 'Yunus', 109),
  _SurahInfo(11, 'Hud', 123), _SurahInfo(12, 'Yusuf', 111),
  _SurahInfo(13, 'Ar-Rad', 43), _SurahInfo(14, 'Ibrahim', 52),
  _SurahInfo(15, 'Al-Hijr', 99), _SurahInfo(16, 'An-Nahl', 128),
  _SurahInfo(17, 'Al-Isra', 111), _SurahInfo(18, 'Al-Kahf', 110),
  _SurahInfo(19, 'Maryam', 98), _SurahInfo(20, 'Ta-Ha', 135),
  _SurahInfo(21, 'Al-Anbiya', 112), _SurahInfo(22, 'Al-Hajj', 78),
  _SurahInfo(23, 'Al-Muminun', 118), _SurahInfo(24, 'An-Nur', 64),
  _SurahInfo(25, 'Al-Furqan', 77), _SurahInfo(26, 'Ash-Shuara', 227),
  _SurahInfo(27, 'An-Naml', 93), _SurahInfo(28, 'Al-Qasas', 88),
  _SurahInfo(29, 'Al-Ankabut', 69), _SurahInfo(30, 'Ar-Rum', 60),
  _SurahInfo(31, 'Luqman', 34), _SurahInfo(32, 'As-Sajdah', 30),
  _SurahInfo(33, 'Al-Ahzab', 73), _SurahInfo(34, 'Saba', 54),
  _SurahInfo(35, 'Fatir', 45), _SurahInfo(36, 'Ya-Sin', 83),
  _SurahInfo(37, 'As-Saffat', 182), _SurahInfo(38, 'Sad', 88),
  _SurahInfo(39, 'Az-Zumar', 75), _SurahInfo(40, 'Ghafir', 85),
  _SurahInfo(41, 'Fussilat', 54), _SurahInfo(42, 'Ash-Shura', 53),
  _SurahInfo(43, 'Az-Zukhruf', 89), _SurahInfo(44, 'Ad-Dukhan', 59),
  _SurahInfo(45, 'Al-Jathiyah', 37), _SurahInfo(46, 'Al-Ahqaf', 35),
  _SurahInfo(47, 'Muhammad', 38), _SurahInfo(48, 'Al-Fath', 29),
  _SurahInfo(49, 'Al-Hujurat', 18), _SurahInfo(50, 'Qaf', 45),
  _SurahInfo(51, 'Adh-Dhariyat', 60), _SurahInfo(52, 'At-Tur', 49),
  _SurahInfo(53, 'An-Najm', 62), _SurahInfo(54, 'Al-Qamar', 55),
  _SurahInfo(55, 'Ar-Rahman', 78), _SurahInfo(56, 'Al-Waqiah', 96),
  _SurahInfo(57, 'Al-Hadid', 29), _SurahInfo(58, 'Al-Mujadilah', 22),
  _SurahInfo(59, 'Al-Hashr', 24), _SurahInfo(60, 'Al-Mumtahanah', 13),
  _SurahInfo(61, 'As-Saff', 14), _SurahInfo(62, 'Al-Jumuah', 11),
  _SurahInfo(63, 'Al-Munafiqun', 11), _SurahInfo(64, 'At-Taghabun', 18),
  _SurahInfo(65, 'At-Talaq', 12), _SurahInfo(66, 'At-Tahrim', 12),
  _SurahInfo(67, 'Al-Mulk', 30), _SurahInfo(68, 'Al-Qalam', 52),
  _SurahInfo(69, 'Al-Haqqah', 52), _SurahInfo(70, 'Al-Maarij', 44),
  _SurahInfo(71, 'Nuh', 28), _SurahInfo(72, 'Al-Jinn', 28),
  _SurahInfo(73, 'Al-Muzzammil', 20), _SurahInfo(74, 'Al-Muddaththir', 56),
  _SurahInfo(75, 'Al-Qiyamah', 40), _SurahInfo(76, 'Al-Insan', 31),
  _SurahInfo(77, 'Al-Mursalat', 50), _SurahInfo(78, 'An-Naba', 40),
  _SurahInfo(79, 'An-Naziat', 46), _SurahInfo(80, 'Abasa', 42),
  _SurahInfo(81, 'At-Takwir', 29), _SurahInfo(82, 'Al-Infitar', 19),
  _SurahInfo(83, 'Al-Mutaffifin', 36), _SurahInfo(84, 'Al-Inshiqaq', 25),
  _SurahInfo(85, 'Al-Buruj', 22), _SurahInfo(86, 'At-Tariq', 17),
  _SurahInfo(87, 'Al-Ala', 19), _SurahInfo(88, 'Al-Ghashiyah', 26),
  _SurahInfo(89, 'Al-Fajr', 30), _SurahInfo(90, 'Al-Balad', 20),
  _SurahInfo(91, 'Ash-Shams', 15), _SurahInfo(92, 'Al-Layl', 21),
  _SurahInfo(93, 'Ad-Duha', 11), _SurahInfo(94, 'Ash-Sharh', 8),
  _SurahInfo(95, 'At-Tin', 8), _SurahInfo(96, 'Al-Alaq', 19),
  _SurahInfo(97, 'Al-Qadr', 5), _SurahInfo(98, 'Al-Bayyinah', 8),
  _SurahInfo(99, 'Az-Zalzalah', 8), _SurahInfo(100, 'Al-Adiyat', 11),
  _SurahInfo(101, 'Al-Qariah', 11), _SurahInfo(102, 'At-Takathur', 8),
  _SurahInfo(103, 'Al-Asr', 3), _SurahInfo(104, 'Al-Humazah', 9),
  _SurahInfo(105, 'Al-Fil', 5), _SurahInfo(106, 'Quraysh', 4),
  _SurahInfo(107, 'Al-Maun', 7), _SurahInfo(108, 'Al-Kawthar', 3),
  _SurahInfo(109, 'Al-Kafirun', 6), _SurahInfo(110, 'An-Nasr', 3),
  _SurahInfo(111, 'Al-Masad', 5), _SurahInfo(112, 'Al-Ikhlas', 4),
  _SurahInfo(113, 'Al-Falaq', 5), _SurahInfo(114, 'An-Nas', 6),
];

const List<String> bengaliSurahNames = [
  'ফাতেহা',
  'বাকারাহ্',
  'আলে-ইমরান',
  'নিসা',
  'মায়িদা',
  'আনআম',
  'আ\'রাফ',
  'আনফাল',
  'তাওবা',
  'ইউনুস',
  'হুদ',
  'ইউসুফ',
  'রা\'দ',
  'ইবরাহীম',
  'হিজর',
  'নাহল',
  'বনী ইসরাঈল',
  'কাহ্ফ',
  'মারইয়াম',
  'ত্বা-হা',
  'আম্বিয়া',
  'হাজ্জ',
  'মু\'মিনুন',
  'নূর',
  'ফুরকান',
  'শুআরা',
  'নামল',
  'ক্বাসাস',
  'আনকাবূত',
  'রূম',
  'লুকমান',
  'সাজ্দা',
  'আহ্যাব',
  'সাবা',
  'ফাতির',
  'ইয়াসীন',
  'সাফ্ফাত',
  'সাদ',
  'যুমার',
  'মু\'মিন',
  'হা-মীম আস-সাজ্দা',
  'শূরা',
  'যুখরুফ',
  'দুখান',
  'জাসিয়া',
  'আহ্কাফ',
  'মুহাম্মদ',
  'ফাত্হ',
  'হুজরাত',
  'ক্বাফ',
  'যারিয়াত',
  'তূর',
  'নাজ্ম',
  'ক্বামার',
  'রহ্মান',
  'ওয়াকি\'আ',
  'হাদীদ',
  'মুজাদালা',
  'হাশ্র',
  'মুমতাহিনাহ',
  'সাফ্ফ',
  'জুমু\'আ',
  'মুনাফিকুন',
  'তাগাবুন',
  'তালাক্ব',
  'তাহরীম',
  'মুল্ক',
  'ক্বালাম',
  'হাক্কা',
  'মা\'আরিজ',
  'নূহ',
  'জিন',
  'মুয্যাম্মিল',
  'মুদ্দাছ্ছির',
  'কিয়ামাহ',
  'দাহ্র/ইনসান',
  'মুরসালাত',
  'নাবা',
  'নাযি\'আত',
  'আবাসা',
  'তাকবীর',
  'ইন্ফিতার',
  'মুতাফ্ফিফীন',
  'ইনশিক্বাক',
  'বুরুজ',
  'তারিক',
  'আ\'লা',
  'গাশিয়া',
  'ফাজ্র',
  'বালাদ',
  'শাম্স',
  'লাইল',
  'দুহা',
  'ইনশিরাহ্',
  'ত্বীন',
  'আলাক্ব',
  'কাদ্র',
  'বায়্যিনাহ',
  'যিল্যাল',
  'আদিয়াত',
  'ক্বারি\'আ',
  'তাকাছুর',
  'আস্র',
  'হুমাযাহ',
  'ফীল',
  'কুরাইশ',
  'মাউন',
  'কাওছার',
  'কাফিরূন',
  'নাস্র',
  'লাহাব',
  'ইখ্লাস',
  'ফালাক',
  'নাস',
];

String bengaliSurahNameForNumber(int number) {
  if (number < 1 || number > bengaliSurahNames.length) {
    throw RangeError.range(number, 1, bengaliSurahNames.length, 'number');
  }
  return bengaliSurahNames[number - 1];
}


bool isValidQuranDivisionVerseSequence(List<String> verseKeys) {
  if (verseKeys.isEmpty) return false;
  late List<int> previous;
  try {
    previous = parseQuranVerseKey(verseKeys.first);
    if (previous[1] > _allSurahs[previous[0] - 1].ayahCount) return false;
    for (final key in verseKeys.skip(1)) {
      final current = parseQuranVerseKey(key);
      if (current[1] > _allSurahs[current[0] - 1].ayahCount) return false;
      final followsInSameSurah = current[0] == previous[0] &&
          current[1] == previous[1] + 1;
      final followsAtSurahBoundary = current[0] == previous[0] + 1 &&
          current[1] == 1 &&
          previous[1] == _allSurahs[previous[0] - 1].ayahCount;
      if (!followsInSameSurah && !followsAtSurahBoundary) return false;
      previous = current;
    }
    return verseKeys.toSet().length == verseKeys.length;
  } on FormatException {
    return false;
  } on RangeError {
    return false;
  }
}

class _ShortSurahsScreenState extends State<ShortSurahsScreen> {
  _QuranBrowseTab _selectedTab = _QuranBrowseTab.surah;
  bool _downloadingAll = false;
  int _downloadedSurahs = 0;

  Future<void> _downloadAllSurahs() async {
    if (_downloadingAll) return;
    setState(() {
      _downloadingAll = true;
      _downloadedSurahs = 0;
    });
    try {
      await downloadAllSurahsForOffline(onProgress: (completed, total) {
        if (mounted) setState(() => _downloadedSurahs = completed);
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('All 114 surahs are ready for offline reading.'),
      ));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
          'Download incomplete. Check your internet connection and retry to continue caching the remaining surahs.',
        ),
      ));
    } finally {
      if (mounted) setState(() => _downloadingAll = false);
    }
  }
  Future<void> _openDivision(int number, {required bool isJuz}) async {
    try {
      final divisionVerses = <Map<String, dynamic>>[];
      for (var page = 1; page <= 20; page++) {
        final response = await http.get(
          buildQuranDivisionUri(
            isJuz: isJuz,
            number: number,
            page: page,
          ),
          headers: const {'Accept': 'application/json'},
        ).timeout(const Duration(seconds: 20));
        if (response.statusCode != 200) {
          throw HttpException('Quran division lookup failed: ${response.statusCode}');
        }
        final body = jsonDecode(response.body) as Map<String, dynamic>;
        final verses = body['verses'] as List<dynamic>?;
        if (verses == null || verses.isEmpty) break;
        divisionVerses.addAll(verses.cast<Map<String, dynamic>>());
        if (!isJuz) break;
        final pagination = body['pagination'] as Map<String, dynamic>?;
        final nextPage = pagination?['next_page'];
        if (nextPage is int) {
          page = nextPage - 1;
        } else if (verses.length < 50) {
          break;
        }
      }
      if (divisionVerses.isEmpty) {
        throw const FormatException('No verses returned for this division.');
      }

      final locations = divisionVerses.map((item) {
        final verseKey = item['verse_key'] as String;
        final location = parseQuranVerseKey(verseKey);
        final chapterId = int.tryParse(item['chapter_id'].toString());
        final expectedAyahCount = _allSurahs[location[0] - 1].ayahCount;
        if (chapterId != location[0] ||
            location[1] > expectedAyahCount) {
          throw FormatException('Invalid chapter/ayah mapping for $verseKey.');
        }
        return (surah: location[0], ayah: location[1]);
      }).toList(growable: false);

      final verseKeys = divisionVerses
          .map((item) => item['verse_key'] as String)
          .toList(growable: false);
      if (!isValidQuranDivisionVerseSequence(verseKeys)) {
        throw const FormatException(
          'Quran division verses are duplicated, missing, or out of order.',
        );
      }
      final surahNumbers = locations.map((item) => item.surah).toSet();
      final surahCache = <int, ShortSurah>{};
      for (final surahNumber in surahNumbers) {
        surahCache[surahNumber] = await loadSurahByNumber(surahNumber);
      }

      final combinedVerses = <ShortSurahVerse>[];
      for (final location in locations) {
        final source = surahCache[location.surah]!;
        final matching = source.verses.where((verse) => verse.number == location.ayah);
        if (matching.isEmpty) {
          throw FormatException('Missing translation for ${location.surah}:${location.ayah}');
        }
        final verse = matching.first;
        combinedVerses.add(ShortSurahVerse(
          number: verse.number,
          arabic: verse.arabic,
          translation: verse.translation,
          translationNotes: verse.translationNotes,
          sourceSurahNumber: source.number,
          sourceSurahNameBn: source.nameBn,
          sourceSurahNameAr: source.nameAr,
        ));
      }

      final title = isJuz
          ? 'জুজ ${toBengaliDigits(number.toString())}'
          : 'পৃষ্ঠা ${toBengaliDigits(number.toString())}';
      final reader = ShortSurah(
        number: 1,
        nameBn: title,
        nameAr: '',
        ayahCount: combinedVerses.length,
        verses: combinedVerses,
      );
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ShortSurahDetailScreen(surah: reader),
      ));
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('কুরআনের অংশটি সম্পূর্ণ লোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।'),
        ),
      );
    }
  }

  Future<void> _openSurah(_SurahInfo info) async {
    try {
      final available = await loadSurahByNumber(info.number);
      if (!mounted) return;
      Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => ShortSurahDetailScreen(surah: available),
      ));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('সূরার তথ্য লোড করা যায়নি। আবার চেষ্টা করুন।')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? const Color(0xFF0B2C24) : const Color(0xFFF2F7F3);
    final appBarBackground = isDark ? const Color(0xFF0F3D2E) : const Color(0xFFE5F0E8);
    final foreground = isDark ? Colors.white : const Color(0xFF173D2D);
    const mutedGreen = Color(0xFF5F8A70);
    const activeYellow = Color(0xFFF5B800);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: appBarBackground,
        foregroundColor: foreground,
        elevation: 0,
        title: Text('আল-কুরআন', style: TextStyle(
          color: foreground, fontWeight: FontWeight.w800,
        )),
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
              child: Row(children: [
                _buildTab('Surah', _QuranBrowseTab.surah, activeYellow, mutedGreen),
                const SizedBox(width: 9),
                _buildTab('Juz', _QuranBrowseTab.juz, activeYellow, mutedGreen),
                const SizedBox(width: 9),
                _buildTab('Page', _QuranBrowseTab.page, activeYellow, mutedGreen),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _downloadingAll ? null : _downloadAllSurahs,
                      icon: _downloadingAll
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.download_for_offline_outlined),
                      label: Text(_downloadingAll
                          ? 'Downloaded $_downloadedSurahs / 114 surahs'
                          : 'Download all 114 surahs for offline reading'),
                    ),
                  ),
                  if (_downloadingAll)
                    LinearProgressIndicator(value: _downloadedSurahs / 114),
                ],
              ),
            ),
            Expanded(child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _buildGrid(key: ValueKey(_selectedTab)),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(String label, _QuranBrowseTab tab, Color active, Color muted) {
    final selected = _selectedTab == tab;
    return Expanded(child: Material(
      color: selected ? active : muted,
      borderRadius: BorderRadius.circular(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: () => setState(() => _selectedTab = tab),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Center(child: Text(label, style: TextStyle(
            color: selected ? const Color(0xFF18382B) : Colors.white,
            fontSize: 14, fontWeight: FontWeight.w800,
          ))),
        ),
      ),
    ));
  }

  Widget _buildGrid({required Key key}) {
    final count = switch (_selectedTab) {
      _QuranBrowseTab.surah => 114,
      _QuranBrowseTab.juz => 30,
      _QuranBrowseTab.page => 604,
    };
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF123A30) : Colors.white;
    final borderColor = isDark ? const Color(0xFF285E4D) : const Color(0xFFD5E4D9);
    final titleColor = isDark ? const Color(0xFFF3FBF6) : const Color(0xFF163C2D);
    final mutedColor = isDark ? const Color(0xFFB9D3C6) : const Color(0xFF64796B);

    return GridView.builder(
          key: key,
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          itemCount: count,
          gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
            maxCrossAxisExtent: 190,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: 132,
          ),
          itemBuilder: (context, index) {
            final surah = _selectedTab == _QuranBrowseTab.surah ? _allSurahs[index] : null;
            final bengaliName = surah == null ? null :
                bengaliSurahNameForNumber(surah.number);
            final title = switch (_selectedTab) {
              _QuranBrowseTab.surah => bengaliName ?? surah!.name,
              _QuranBrowseTab.juz => 'জুজ ${toBengaliDigits((index + 1).toString())}',
              _QuranBrowseTab.page => 'পৃষ্ঠা ${toBengaliDigits((index + 1).toString())}',
            };
            final subtitle = switch (_selectedTab) {
              _QuranBrowseTab.surah => 'সূরা নং ${toBengaliDigits(surah!.number.toString())}',
              _QuranBrowseTab.juz => '৩০ জুজের মধ্যে',
              _QuranBrowseTab.page => '৬০৪ পৃষ্ঠার মধ্যে',
            };
            final detail = surah == null
                ? (_selectedTab == _QuranBrowseTab.juz
                    ? 'কুরআনের ${toBengaliDigits((index + 1).toString())}তম জুজ'
                    : 'মুশাফের ${toBengaliDigits((index + 1).toString())}তম পৃষ্ঠা')
                : '${surah.name}  •  ${toBengaliDigits(surah.ayahCount.toString())} আয়াত';

            return Material(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: () {
                  if (_selectedTab == _QuranBrowseTab.surah) {
                    _openSurah(surah!);
                  } else {
                    _openDivision(index + 1, isJuz: _selectedTab == _QuranBrowseTab.juz);
                  }
                },
                child: Ink(
                  decoration: BoxDecoration(
                    border: Border.all(color: borderColor),
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(isDark ? 0.10 : 0.035), blurRadius: 12, offset: const Offset(0, 4)),
                    ],
                  ),
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 34, height: 34,
                        decoration: BoxDecoration(color: scheme.primary.withOpacity(isDark ? 0.28 : 0.10), shape: BoxShape.circle),
                        alignment: Alignment.center,
                        child: Icon(Icons.menu_book_rounded, color: scheme.primary, size: 19),
                      ),
                      const SizedBox(height: 8),
                      Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                        style: TextStyle(color: titleColor, fontSize: 15, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text(subtitle, textAlign: TextAlign.center,
                        style: TextStyle(color: mutedColor, fontSize: 11.5, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(detail, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                        style: TextStyle(color: mutedColor, fontSize: 10)),
                    ],
                  ),
                ),
              ),
            );
          },
    );
  }
}

class ShortSurahDetailScreen extends StatefulWidget {
  const ShortSurahDetailScreen({
    super.key,
    required this.surah,
    this.initialAyah = 1,
  });

  final ShortSurah surah;
  final int initialAyah;

  @override
  State<ShortSurahDetailScreen> createState() => _ShortSurahDetailScreenState();
}

class _ShortSurahDetailScreenState extends State<ShortSurahDetailScreen> with WidgetsBindingObserver {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _completed = false;
  bool _isBookmarked = false;
  bool _bookmarkLoading = false;
  bool _audioLoading = false;
  bool _autoPlayNextAyah = false;
  bool _showFullTafsir = false;
  int _audioOperationId = 0;
  final AudioPlayer _audioPlayer = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  late final StreamSubscription<PlayerState> _playerStateSubscription;

  ShortSurahVerse get _currentVerse => widget.surah.verses[_currentIndex];
  int get _currentSurahNumber => _currentVerse.sourceSurahNumber ?? widget.surah.number;
  String get _currentSurahNameBn => _currentVerse.sourceSurahNameBn ?? widget.surah.nameBn;
  String get _bookmarkId => '$_currentSurahNumber:${_currentVerse.number}';
  String get _audioUrl => buildAyahAudioUrl(_currentSurahNumber, _currentVerse.number);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentIndex = (widget.initialAyah - 1)
        .clamp(0, widget.surah.verses.length - 1)
        .toInt();
    _pageController = PageController(initialPage: _currentIndex);
    _loadBookmark();
    QuranActivityTracker.instance.recordAyah(
      _currentSurahNumber,
      _currentVerse.number,
    );
    QuranActivityTracker.instance.startReading();
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      QuranActivityTracker.instance.startReading();
    } else {
      QuranActivityTracker.instance.stopReading();
    }
  }

  Future<void> _loadBookmark() async {
    final itemId = _bookmarkId;
    try {
      final saved = await AppDatabase.instance.isBookmarked('quran_ayah', itemId);
      if (mounted && itemId == _bookmarkId) {
        setState(() => _isBookmarked = saved);
      }
    } catch (_) {
      if (mounted && itemId == _bookmarkId) {
        setState(() => _isBookmarked = false);
      }
    }
  }

  Future<void> _toggleBookmark() async {
    if (_bookmarkLoading) return;
    setState(() => _bookmarkLoading = true);
    try {
      final itemId = _bookmarkId;
      final next = !_isBookmarked;
      await AppDatabase.instance.setBookmarked(
        itemType: 'quran_ayah',
        itemId: itemId,
        bookmarked: next,
      );
      if (!mounted || itemId != _bookmarkId) return;
      setState(() => _isBookmarked = next);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(next ? 'আয়াতটি বুকমার্কে সংরক্ষিত হয়েছে।' : 'বুকমার্ক থেকে সরানো হয়েছে।')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('বুকমার্ক সংরক্ষণ করা যায়নি। আবার চেষ্টা করুন।')),
      );
    } finally {
      if (mounted) setState(() => _bookmarkLoading = false);
    }
  }

  Future<void> _toggleAudio() async {
    if (_audioLoading) return;
    final operationId = ++_audioOperationId;
    setState(() => _audioLoading = true);
    try {
      if (_playerState == PlayerState.playing) {
        await _audioPlayer.pause();
      } else if (_playerState == PlayerState.paused) {
        await _audioPlayer.resume();
      } else {
        await _audioPlayer.stop();
        await _audioPlayer.play(UrlSource(_audioUrl));
      }
    } catch (_) {
      if (!mounted || operationId != _audioOperationId) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অডিও চালানো যাচ্ছে না। ইন্টারনেট সংযোগ পরীক্ষা করুন।')),
      );
    } finally {
      if (mounted && operationId == _audioOperationId) {
        setState(() => _audioLoading = false);
      }
    }
  }

  Future<void> _stopAudioForNavigation() async {
    if (_playerState == PlayerState.stopped && !_audioLoading) return;
    final operationId = ++_audioOperationId;
    if (mounted) setState(() => _audioLoading = true);
    try {
      await _audioPlayer.stop();
    } catch (_) {
      // Navigation should continue even if the audio service cannot stop.
    } finally {
      if (mounted && operationId == _audioOperationId) {
        setState(() {
          _playerState = PlayerState.stopped;
          _audioLoading = false;
        });
      }
    }
  }

  Future<void> _showMakhrajGuide() async {
    final theme = Theme.of(context);
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'মাখরাজ সহায়িকা',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'আরবি হরফের উচ্চারণের প্রধান ৫টি স্থান এবং ১৭টি নির্দিষ্ট মাখরাজ রয়েছে।',
                ),
                const SizedBox(height: 14),
                _makhrajGuideItem(
                  '১. আল-জাওফ (الجوف)',
                  'মুখ ও গলার ভেতরের ফাঁকা স্থান। মাদ্দের অক্ষর: ا و ي',
                ),
                _makhrajGuideItem(
                  '২. আল-হালক (الحلق)',
                  'গলা। গভীর, মধ্য ও ওপরের অংশ থেকে উচ্চারিত হরফ: ء ه ع ح غ خ',
                ),
                _makhrajGuideItem(
                  '৩. আল-লিসান (اللسان)',
                  'জিহ্বা। ক্বাফ, কাফ, জীম, শীন, দাদসহ অধিকাংশ আরবি হরফ জিহ্বার বিভিন্ন অংশ থেকে উচ্চারিত হয়।',
                ),
                _makhrajGuideItem(
                  '৪. আশ-শাফাতান (الشفتان)',
                  'দুই ঠোঁট। ফা (ف), বা (ب), মীম (م) এবং সাধারণ ওয়াও (و)।',
                ),
                _makhrajGuideItem(
                  '৫. আল-খাইশুম (الخيشوم)',
                  'নাসারন্ধ্রের পথ। গুন্নাহর নাসিক্য ধ্বনি এখান থেকে আসে, বিশেষ করে নূন ও মীমের নির্দিষ্ট তাজবিদি অবস্থায়।',
                ),
                const SizedBox(height: 8),
                Text(
                  'এই লেখা অনুশীলনের সহায়ক মাত্র। সঠিক উচ্চারণ শেখার জন্য যোগ্য শিক্ষকের কাছে শুনে ও পড়ে অনুশীলন করুন।',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                const Text(
                  'তথ্যসূত্র: Makharij al-Huruf, Tajweed course materials.',
                  style: TextStyle(fontSize: 11),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _makhrajGuideItem(String title, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 3),
          Text(description),
        ],
      ),
    );
  }

  Future<void> _shareAyah() async {
    final verse = _currentVerse;
    final text = buildAyahShareText(
      surahName: _currentSurahNameBn,
      ayahNumber: verse.number,
      arabic: verse.arabic,
      translation: verse.translation,
    );
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('শেয়ার করা যায়নি। আবার চেষ্টা করুন।')),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    QuranActivityTracker.instance.stopReading();
    _playerStateSubscription.cancel();
    _pageController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _goToVerse(int index) {
    if (index < 0 || index >= widget.surah.verses.length) return;
    _stopAudioForNavigation();
    setState(() {
      _currentIndex = index;
      _completed = false;
      _isBookmarked = false;
      _showFullTafsir = false;
    });
    _loadBookmark();
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final pageBackground = isDark ? const Color(0xFF061D19) : scheme.surface;
    final appBarBackground = isDark ? const Color(0xFF06382F) : scheme.primary;
    final onAppBar = isDark ? Colors.white : scheme.onPrimary;
    final panelBackground = isDark ? const Color(0xFF0B3028) : scheme.surfaceContainerLow;
    final secondaryPanelBackground = isDark ? const Color(0xFF0C3B30) : scheme.surfaceContainer;
    final panelBorder = isDark ? const Color(0xFF125B46) : scheme.outlineVariant;
    final primaryText = isDark ? Colors.white : scheme.onSurface;
    final secondaryText = isDark ? const Color(0xFFB8D8CE) : scheme.onSurfaceVariant;
    final accent = isDark ? const Color(0xFF20C879) : scheme.primary;
    final onAccent = isDark ? Colors.white : scheme.onPrimary;
    final progressTrack = isDark ? const Color(0xFF16483B) : scheme.surfaceContainerHighest;
    final total = widget.surah.verses.length;
    final progress = (_currentIndex + 1) / total;

    return Scaffold(
      backgroundColor: pageBackground,
      appBar: AppBar(
        backgroundColor: appBarBackground,
        foregroundColor: onAppBar,
        centerTitle: true,
        title: Column(
          children: [
            Text(
              _currentSurahNameBn,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              '${toBengaliDigits(total.toString())} আয়াত',
              style: TextStyle(fontSize: 12, color: onAppBar),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: _isBookmarked ? 'বুকমার্ক সরান' : 'বুকমার্ক',
            onPressed: _bookmarkLoading ? null : _toggleBookmark,
            icon: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
          ),
          IconButton(
            tooltip: 'শেয়ার',
            onPressed: _shareAyah,
            icon: const Icon(Icons.share_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border.all(color: panelBorder),
                borderRadius: BorderRadius.circular(22),
                color: scheme.surfaceContainer,
              ),
              child: Row(
                children: [
                  Text(
                    '${toBengaliDigits((_currentIndex + 1).toString())} / ${toBengaliDigits(total.toString())}',
                    style: TextStyle(color: primaryText, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 9,
                        backgroundColor: progressTrack,
                        valueColor: AlwaysStoppedAnimation(accent),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${toBengaliDigits((progress * 100).round().toString())}%',
                    style: TextStyle(color: primaryText, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              physics: const PageScrollPhysics(),
              itemCount: total,
              onPageChanged: (index) {
                final shouldAutoPlay = _autoPlayNextAyah;
                _stopAudioForNavigation().then((_) {
                  if (shouldAutoPlay && mounted && _currentIndex == index) _toggleAudio();
                });
                setState(() {
                  _currentIndex = index;
                  _completed = false;
                  _isBookmarked = false;
                });
                final verse = widget.surah.verses[index];
                QuranActivityTracker.instance.recordAyah(
                  verse.sourceSurahNumber ?? widget.surah.number,
                  verse.number,
                );
                _loadBookmark();
              },
              itemBuilder: (context, index) {
                final verse = widget.surah.verses[index];
                final shortTafsir = buildShortTafsir(verse.translationNotes);
                return ListView(
                  key: ValueKey('${widget.surah.number}-${verse.sourceSurahNumber ?? widget.surah.number}-$index'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                  children: [
                    Container(
                      height: 108,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: isDark
                              ? const [Color(0xFF0B5144), Color(0xFF092B26)]
                              : [scheme.primary.withOpacity(0.95), scheme.primary.withOpacity(0.72)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: CustomPaint(
                          painter: _MosqueHeaderPainter(
                            color: Colors.white.withOpacity(isDark ? 0.30 : 0.24),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                      decoration: BoxDecoration(
                        color: panelBackground,
                        border: Border.all(color: panelBorder),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Text(
                                  'আয়াত ${toBengaliDigits(verse.number.toString())}',
                                  style: TextStyle(color: onAccent, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          Directionality(
                            textDirection: TextDirection.rtl,
                            child: Text(
                              verse.arabic,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 32,
                                height: 2.0,
                                color: primaryText,
                                fontFamily: 'Amiri',
                              ),
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            'বাংলা প্রতিবর্ণায়ন',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 7),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.fromLTRB(15, 15, 15, 15),
                            decoration: BoxDecoration(
                              color: secondaryPanelBackground,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: panelBorder),
                            ),
                            child: getVerifiedBengaliPronunciation(verse) != null
                                ? SelectableText(
                                    getVerifiedBengaliPronunciation(verse)!,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: primaryText,
                                      fontSize: 22,
                                      height: 1.9,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: 0.1,
                                    ),
                                  )
                                : Text(
                                    'সরকারি Arabic-Bangla কুরআন ই-বুকে বাংলা প্রতিবর্ণায়ন রয়েছে। এই আয়াতের আরবি পাঠ ও নম্বরের সঙ্গে মিলিয়ে যাচাই শেষ না হওয়া পর্যন্ত ভুল লেখা দেখানো হবে না।',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: secondaryText,
                                      fontSize: 14,
                                      height: 1.7,
                                    ),
                                  ),
                          ),
                          Align(
                            alignment: Alignment.center,
                            child: TextButton.icon(
                              onPressed: _showMakhrajGuide,
                              icon: const Icon(Icons.record_voice_over_outlined),
                              label: const Text('মাখরাজ সহায়িকা'),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Divider(color: panelBorder),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                tooltip: 'পূর্ববর্তী আয়াত',
                                onPressed: _currentIndex == 0 ? null : () => _goToVerse(_currentIndex - 1),
                                icon: const Icon(Icons.skip_previous_rounded, size: 27),
                                style: IconButton.styleFrom(
                                  fixedSize: const Size.square(52),
                                  backgroundColor: secondaryPanelBackground,
                                  foregroundColor: primaryText,
                                  disabledForegroundColor: secondaryText.withOpacity(0.38),
                                  side: BorderSide(color: panelBorder),
                                ),
                              ),
                              const SizedBox(width: 22),
                              Material(
                                color: accent.withOpacity(isDark ? 0.24 : 0.12),
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: _audioLoading ? null : _toggleAudio,
                                  child: SizedBox(
                                    width: 76,
                                    height: 76,
                                    child: Center(
                                      child: _audioLoading
                                          ? SizedBox(
                                              width: 27,
                                              height: 27,
                                              child: CircularProgressIndicator(strokeWidth: 2.5, color: accent),
                                            )
                                          : Icon(
                                              _playerState == PlayerState.playing
                                                  ? Icons.pause_rounded
                                                  : Icons.play_arrow_rounded,
                                              size: 43,
                                              color: accent,
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 22),
                              IconButton(
                                tooltip: 'পরবর্তী আয়াত',
                                onPressed: _currentIndex == total - 1 ? null : () => _goToVerse(_currentIndex + 1),
                                icon: const Icon(Icons.skip_next_rounded, size: 27),
                                style: IconButton.styleFrom(
                                  fixedSize: const Size.square(52),
                                  backgroundColor: secondaryPanelBackground,
                                  foregroundColor: primaryText,
                                  disabledForegroundColor: secondaryText.withOpacity(0.38),
                                  side: BorderSide(color: panelBorder),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'বাংলা অর্থ',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            verse.translation,
                            textAlign: TextAlign.center,
                            style: TextStyle(color: primaryText, fontSize: 23, height: 1.8, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    if (shortTafsir.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Material(
                        color: secondaryPanelBackground,
                        shape: RoundedRectangleBorder(
                          side: BorderSide(color: panelBorder),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.lightbulb_outline, color: accent),
                                SizedBox(width: 10),
                                Text(
                                  'সংক্ষিপ্ত তাফসির',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              toBengaliDigits(shortTafsir),
                              style: TextStyle(color: primaryText, fontSize: 18, height: 1.7),
                            ),
                            const SizedBox(height: 8),
                            InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setState(() => _showFullTafsir = !_showFullTafsir),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'বিস্তারিত তাফসির ও টীকা',
                                        style: TextStyle(color: secondaryText, fontSize: 14),
                                      ),
                                    ),
                                    Icon(
                                      _showFullTafsir ? Icons.expand_less : Icons.expand_more,
                                      color: secondaryText,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (_showFullTafsir)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(4, 4, 4, 8),
                                child: SelectableText.rich(
                                  TextSpan(
                                    children: buildTranslationNoteSpans(
                                      verse.translationNotes,
                                      TextStyle(color: secondaryText, height: 1.6),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Material(
                      color: panelBackground,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: panelBorder),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile.adaptive(
                      dense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14),
                      value: _autoPlayNextAyah,
                      activeColor: accent,
                      title: Text(
                        'পরের আয়াত স্বয়ংক্রিয়ভাবে চালান',
                        style: TextStyle(color: primaryText, fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text(
                        'সোয়াইপ করলে পরের আয়াতের তিলাওয়াত শুরু হবে',
                        style: TextStyle(color: secondaryText, fontSize: 11),
                      ),
                        onChanged: (value) => setState(() => _autoPlayNextAyah = value),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('quran_mark_ayah_read'),
                      onPressed: () => setState(() => _completed = !_completed),
                      icon: Icon(
                        _completed ? Icons.check_circle_rounded : Icons.circle_outlined,
                      ),
                      label: Text(_completed ? 'আয়াতটি পড়া হয়েছে' : 'পড়া হয়েছে চিহ্নিত করুন'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _completed ? accent : primaryText,
                        side: BorderSide(color: _completed ? accent : panelBorder),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ),
                  ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}


class _MosqueHeaderPainter extends CustomPainter {
  const _MosqueHeaderPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final sx = size.width / 360;
    final sy = size.height / 108;
    double x(double value) => value * sx;
    double y(double value) => value * sy;
    final fill = Paint()..color = color;
    final soft = Paint()..color = color.withOpacity(0.52);
    final center = x(180);
    final ground = y(101);

    // Balanced outer minarets.
    for (final mx in [x(83), x(277)]) {
      final shaft = Rect.fromLTRB(mx - x(7), y(35), mx + x(7), ground);
      canvas.drawRRect(
        RRect.fromRectAndRadius(shaft, Radius.circular(x(5))),
        fill,
      );
      final cap = Path()
        ..moveTo(mx - x(11), y(37))
        ..lineTo(mx, y(16))
        ..lineTo(mx + x(11), y(37))
        ..close();
      canvas.drawPath(cap, fill);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(mx - x(11), y(69), mx + x(11), y(74)),
          Radius.circular(x(2)),
        ),
        soft,
      );
      canvas.drawRect(Rect.fromLTRB(mx - x(2), y(7), mx + x(2), y(17)), fill);
      canvas.drawCircle(Offset(mx, y(5)), x(3), fill);
      canvas.drawCircle(Offset(mx, y(49)), x(2.3), soft);
    }

    // Mosque body and three aligned domes.
    final body = Rect.fromLTRB(x(112), y(60), x(248), ground);
    canvas.drawRRect(
      RRect.fromRectAndRadius(body, Radius.circular(x(8))),
      fill,
    );
    final mainDome = Path()
      ..moveTo(x(141), y(62))
      ..cubicTo(x(143), y(20), x(217), y(20), x(219), y(62))
      ..close();
    canvas.drawPath(mainDome, fill);
    final leftDome = Path()
      ..moveTo(x(113), y(68))
      ..cubicTo(x(116), y(45), x(146), y(45), x(149), y(68))
      ..close();
    final rightDome = Path()
      ..moveTo(x(211), y(68))
      ..cubicTo(x(214), y(45), x(244), y(45), x(247), y(68))
      ..close();
    canvas.drawPath(leftDome, soft);
    canvas.drawPath(rightDome, soft);
    canvas.drawRect(Rect.fromLTRB(center - x(2), y(8), center + x(2), y(24)), fill);
    canvas.drawCircle(Offset(center, y(6)), x(3.4), fill);

    // Arched entrance and evenly spaced windows.
    final door = Rect.fromLTRB(x(166), y(74), x(194), ground);
    canvas.drawRRect(
      RRect.fromRectAndCorners(
        door,
        topLeft: Radius.circular(x(14)),
        topRight: Radius.circular(x(14)),
      ),
      soft,
    );
    for (final wx in [x(131), x(229)]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(wx - x(5), y(75), wx + x(5), y(88)),
          Radius.circular(x(5)),
        ),
        soft,
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(x(101), y(96), x(259), y(103)),
        Radius.circular(x(3)),
      ),
      soft,
    );
  }

  @override
  bool shouldRepaint(covariant _MosqueHeaderPainter oldDelegate) =>
      oldDelegate.color != color;
}
