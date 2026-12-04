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
    this.sourceSurahNumber,
    this.sourceSurahNameBn,
    this.sourceSurahNameAr,
  });

  final int number;
  final String arabic;
  final String translation;
  final String translationNotes;
  final int? sourceSurahNumber;
  final String? sourceSurahNameBn;
  final String? sourceSurahNameAr;

  factory ShortSurahVerse.fromJson(Map<String, dynamic> json) {
    return ShortSurahVerse(
      number: json['number'] as int,
      arabic: json['arabic'] as String,
      translation: json['translation'] as String,
      translationNotes: json['translation_notes'] as String? ?? '',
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

String buildBengaliPronunciationImageUrl(int surahNumber, int ayahNumber) {
  if (surahNumber < 1 || surahNumber > 114 || ayahNumber < 1) {
    throw RangeError('Invalid Quran surah or ayah number.');
  }
  return 'https://quranapibn.sayed.app/images/bengaliP/'
      '$surahNumber/$surahNumber-$ayahNumber.png';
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
  const _SurahInfo(this.number, this.name, this.nameBn, this.ayahCount, this.revelationPlace);
  final int number;
  final String name;
  final String nameBn;
  final int ayahCount;
  final String revelationPlace;
  String get displayNameBn => 'সূরা $nameBn';
  String get revelationLabel => revelationPlace == 'makkah' ? 'মাক্কী' : 'মাদানী';
}

String getBengaliSurahName(int number) => _surahInfo(number).displayNameBn;
String getEnglishSurahName(int number) => 'Surah ${_surahInfo(number).name}';
String getSurahRevelationLabel(int number) => _surahInfo(number).revelationLabel;

_SurahInfo _surahInfo(int number) {
  if (number < 1 || number > _allSurahs.length) {
    throw RangeError.range(number, 1, 114, 'number');
  }
  return _allSurahs[number - 1];
}

const List<_SurahInfo> _allSurahs = [
  _SurahInfo(1, 'Al-Fatihah', 'আল ফাতিহা', 7, 'makkah'),
  _SurahInfo(2, 'Al-Baqarah', 'আল বাকারা', 286, 'madinah'),
  _SurahInfo(3, 'Ali Imran', 'আল ইমরান', 200, 'madinah'),
  _SurahInfo(4, 'An-Nisa', 'আন নিসা', 176, 'madinah'),
  _SurahInfo(5, 'Al-Maidah', 'আল মায়িদাহ', 120, 'madinah'),
  _SurahInfo(6, 'Al-Anam', 'আল আনআম', 165, 'makkah'),
  _SurahInfo(7, 'Al-Araf', 'আল আরাফ', 206, 'makkah'),
  _SurahInfo(8, 'Al-Anfal', 'আল আনফাল', 75, 'madinah'),
  _SurahInfo(9, 'At-Tawbah', 'আত তাওবাহ', 129, 'madinah'),
  _SurahInfo(10, 'Yunus', 'ইউনুস', 109, 'makkah'),
  _SurahInfo(11, 'Hud', 'হুদ', 123, 'makkah'),
  _SurahInfo(12, 'Yusuf', 'ইউসুফ', 111, 'makkah'),
  _SurahInfo(13, 'Ar-Rad', 'আর রাদ', 43, 'madinah'),
  _SurahInfo(14, 'Ibrahim', 'ইবরাহিম', 52, 'makkah'),
  _SurahInfo(15, 'Al-Hijr', 'আল হিজর', 99, 'makkah'),
  _SurahInfo(16, 'An-Nahl', 'আন নাহল', 128, 'makkah'),
  _SurahInfo(17, 'Al-Isra', 'আল ইসরা', 111, 'makkah'),
  _SurahInfo(18, 'Al-Kahf', 'আল কাহফ', 110, 'makkah'),
  _SurahInfo(19, 'Maryam', 'মারইয়াম', 98, 'makkah'),
  _SurahInfo(20, 'Ta-Ha', 'ত্বা-হা', 135, 'makkah'),
  _SurahInfo(21, 'Al-Anbiya', 'আল আম্বিয়া', 112, 'makkah'),
  _SurahInfo(22, 'Al-Hajj', 'আল হাজ্জ', 78, 'madinah'),
  _SurahInfo(23, 'Al-Muminun', 'আল মুমিনুন', 118, 'makkah'),
  _SurahInfo(24, 'An-Nur', 'আন নূর', 64, 'madinah'),
  _SurahInfo(25, 'Al-Furqan', 'আল ফুরকান', 77, 'makkah'),
  _SurahInfo(26, 'Ash-Shuara', 'আশ শুআরা', 227, 'makkah'),
  _SurahInfo(27, 'An-Naml', 'আন নমল', 93, 'makkah'),
  _SurahInfo(28, 'Al-Qasas', 'আল কাসাস', 88, 'makkah'),
  _SurahInfo(29, 'Al-Ankabut', 'আল আনকাবুত', 69, 'makkah'),
  _SurahInfo(30, 'Ar-Rum', 'আর রূম', 60, 'makkah'),
  _SurahInfo(31, 'Luqman', 'লুকমান', 34, 'makkah'),
  _SurahInfo(32, 'As-Sajdah', 'আস সাজদাহ', 30, 'makkah'),
  _SurahInfo(33, 'Al-Ahzab', 'আল আহযাব', 73, 'madinah'),
  _SurahInfo(34, 'Saba', 'সাবা', 54, 'makkah'),
  _SurahInfo(35, 'Fatir', 'ফাতির', 45, 'makkah'),
  _SurahInfo(36, 'Ya-Sin', 'ইয়া-সিন', 83, 'makkah'),
  _SurahInfo(37, 'As-Saffat', 'আস সাফফাত', 182, 'makkah'),
  _SurahInfo(38, 'Sad', 'সোয়াদ', 88, 'makkah'),
  _SurahInfo(39, 'Az-Zumar', 'আয যুমার', 75, 'makkah'),
  _SurahInfo(40, 'Ghafir', 'গাফির', 85, 'makkah'),
  _SurahInfo(41, 'Fussilat', 'ফুসসিলাত', 54, 'makkah'),
  _SurahInfo(42, 'Ash-Shura', 'আশ শূরা', 53, 'makkah'),
  _SurahInfo(43, 'Az-Zukhruf', 'আয যুখরুফ', 89, 'makkah'),
  _SurahInfo(44, 'Ad-Dukhan', 'আদ দুখান', 59, 'makkah'),
  _SurahInfo(45, 'Al-Jathiyah', 'আল জাসিয়াহ', 37, 'makkah'),
  _SurahInfo(46, 'Al-Ahqaf', 'আল আহকাফ', 35, 'makkah'),
  _SurahInfo(47, 'Muhammad', 'মুহাম্মাদ', 38, 'madinah'),
  _SurahInfo(48, 'Al-Fath', 'আল ফাতহ', 29, 'madinah'),
  _SurahInfo(49, 'Al-Hujurat', 'আল হুজুরাত', 18, 'madinah'),
  _SurahInfo(50, 'Qaf', 'ক্বাফ', 45, 'makkah'),
  _SurahInfo(51, 'Adh-Dhariyat', 'আয যারিয়াত', 60, 'makkah'),
  _SurahInfo(52, 'At-Tur', 'আত তূর', 49, 'makkah'),
  _SurahInfo(53, 'An-Najm', 'আন নাজম', 62, 'makkah'),
  _SurahInfo(54, 'Al-Qamar', 'আল কামার', 55, 'makkah'),
  _SurahInfo(55, 'Ar-Rahman', 'আর রহমান', 78, 'makkah'),
  _SurahInfo(56, 'Al-Waqiah', 'আল ওয়াকিয়াহ', 96, 'makkah'),
  _SurahInfo(57, 'Al-Hadid', 'আল হাদিদ', 29, 'madinah'),
  _SurahInfo(58, 'Al-Mujadilah', 'আল মুজাদালাহ', 22, 'madinah'),
  _SurahInfo(59, 'Al-Hashr', 'আল হাশর', 24, 'madinah'),
  _SurahInfo(60, 'Al-Mumtahanah', 'আল মুমতাহিনাহ', 13, 'madinah'),
  _SurahInfo(61, 'As-Saff', 'আস সফ', 14, 'madinah'),
  _SurahInfo(62, 'Al-Jumuah', 'আল জুমুআহ', 11, 'madinah'),
  _SurahInfo(63, 'Al-Munafiqun', 'আল মুনাফিকুন', 11, 'madinah'),
  _SurahInfo(64, 'At-Taghabun', 'আত তাগাবুন', 18, 'madinah'),
  _SurahInfo(65, 'At-Talaq', 'আত তালাক', 12, 'madinah'),
  _SurahInfo(66, 'At-Tahrim', 'আত তাহরিম', 12, 'madinah'),
  _SurahInfo(67, 'Al-Mulk', 'আল মুলক', 30, 'makkah'),
  _SurahInfo(68, 'Al-Qalam', 'আল কলম', 52, 'makkah'),
  _SurahInfo(69, 'Al-Haqqah', 'আল হাক্কাহ', 52, 'makkah'),
  _SurahInfo(70, 'Al-Maarij', 'আল মাআরিজ', 44, 'makkah'),
  _SurahInfo(71, 'Nuh', 'নূহ', 28, 'makkah'),
  _SurahInfo(72, 'Al-Jinn', 'আল জিন', 28, 'makkah'),
  _SurahInfo(73, 'Al-Muzzammil', 'আল মুযযাম্মিল', 20, 'makkah'),
  _SurahInfo(74, 'Al-Muddaththir', 'আল মুদ্দাসসির', 56, 'makkah'),
  _SurahInfo(75, 'Al-Qiyamah', 'আল কিয়ামাহ', 40, 'makkah'),
  _SurahInfo(76, 'Al-Insan', 'আল ইনসান', 31, 'madinah'),
  _SurahInfo(77, 'Al-Mursalat', 'আল মুরসালাত', 50, 'makkah'),
  _SurahInfo(78, 'An-Naba', 'আন নাবা', 40, 'makkah'),
  _SurahInfo(79, 'An-Naziat', 'আন নাযিআত', 46, 'makkah'),
  _SurahInfo(80, 'Abasa', 'আবাসা', 42, 'makkah'),
  _SurahInfo(81, 'At-Takwir', 'আত তাকভির', 29, 'makkah'),
  _SurahInfo(82, 'Al-Infitar', 'আল ইনফিতার', 19, 'makkah'),
  _SurahInfo(83, 'Al-Mutaffifin', 'আল মুতাফফিফিন', 36, 'madinah'),
  _SurahInfo(84, 'Al-Inshiqaq', 'আল ইনশিকাক', 25, 'makkah'),
  _SurahInfo(85, 'Al-Buruj', 'আল বুরুজ', 22, 'makkah'),
  _SurahInfo(86, 'At-Tariq', 'আত তারিক', 17, 'makkah'),
  _SurahInfo(87, 'Al-Ala', 'আল আ\'লা', 19, 'makkah'),
  _SurahInfo(88, 'Al-Ghashiyah', 'আল গাশিয়াহ', 26, 'makkah'),
  _SurahInfo(89, 'Al-Fajr', 'আল ফজর', 30, 'makkah'),
  _SurahInfo(90, 'Al-Balad', 'আল বালাদ', 20, 'makkah'),
  _SurahInfo(91, 'Ash-Shams', 'আশ শামস', 15, 'makkah'),
  _SurahInfo(92, 'Al-Layl', 'আল লাইল', 21, 'makkah'),
  _SurahInfo(93, 'Ad-Duha', 'আদ দুহা', 11, 'makkah'),
  _SurahInfo(94, 'Ash-Sharh', 'আশ শারহ', 8, 'makkah'),
  _SurahInfo(95, 'At-Tin', 'আত তিন', 8, 'makkah'),
  _SurahInfo(96, 'Al-Alaq', 'আল আলাক', 19, 'makkah'),
  _SurahInfo(97, 'Al-Qadr', 'আল কদর', 5, 'makkah'),
  _SurahInfo(98, 'Al-Bayyinah', 'আল বাইয়িনাহ', 8, 'madinah'),
  _SurahInfo(99, 'Az-Zalzalah', 'আয যিলযাল', 8, 'madinah'),
  _SurahInfo(100, 'Al-Adiyat', 'আল আদিয়াত', 11, 'makkah'),
  _SurahInfo(101, 'Al-Qariah', 'আল কারিআহ', 11, 'makkah'),
  _SurahInfo(102, 'At-Takathur', 'আত তাকাসুর', 8, 'makkah'),
  _SurahInfo(103, 'Al-Asr', 'আল আসর', 3, 'makkah'),
  _SurahInfo(104, 'Al-Humazah', 'আল হুমাযাহ', 9, 'makkah'),
  _SurahInfo(105, 'Al-Fil', 'আল ফিল', 5, 'makkah'),
  _SurahInfo(106, 'Quraysh', 'কুরাইশ', 4, 'makkah'),
  _SurahInfo(107, 'Al-Maun', 'আল মাউন', 7, 'makkah'),
  _SurahInfo(108, 'Al-Kawthar', 'আল কাউসার', 3, 'makkah'),
  _SurahInfo(109, 'Al-Kafirun', 'আল কাফিরুন', 6, 'makkah'),
  _SurahInfo(110, 'An-Nasr', 'আন নাসর', 3, 'madinah'),
  _SurahInfo(111, 'Al-Masad', 'আল মাসাদ', 5, 'makkah'),
  _SurahInfo(112, 'Al-Ikhlas', 'আল ইখলাস', 4, 'makkah'),
  _SurahInfo(113, 'Al-Falaq', 'আল ফালাক', 5, 'makkah'),
  _SurahInfo(114, 'An-Nas', 'আন নাস', 6, 'makkah'),
];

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
        final location = parseQuranVerseKey(item['verse_key'] as String);
        return (surah: location[0], ayah: location[1]);
      }).toList(growable: false);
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
          sourceSurahNameBn: getBengaliSurahName(source.number),
          sourceSurahNameAr: source.nameAr,
        ));
      }

      final title = isJuz ? 'জুজ ${toBengaliDigits(number.toString())}' :
          'পারা/পৃষ্ঠা ${toBengaliDigits(number.toString())}';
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
    const background = Color(0xFF0F3D2E);
    const mutedGreen = Color(0xFF6F9B83);
    const activeYellow = Color(0xFFF5B800);
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text('Al Quran', style: TextStyle(
          color: Colors.white, fontWeight: FontWeight.w700,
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
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: _SourceAttribution(),
            ),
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
    return GridView.builder(
      key: key,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      itemCount: count,
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 190,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 112,
      ),
      itemBuilder: (context, index) {
        final info = _selectedTab == _QuranBrowseTab.surah ? _allSurahs[index] : null;
        final title = switch (_selectedTab) {
          _QuranBrowseTab.surah => info!.displayNameBn,
          _QuranBrowseTab.juz => 'Juz ${index + 1}',
          _QuranBrowseTab.page => 'Page ${index + 1}',
        };
        return Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              if (_selectedTab == _QuranBrowseTab.surah) {
                _openSurah(_allSurahs[index]);
              } else {
                _openDivision(
                  index + 1,
                  isJuz: _selectedTab == _QuranBrowseTab.juz,
                );
              }
            },
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: const Color(0xFF6F9B83), width: 1.2),
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 14,
                      fontWeight: FontWeight.w800)),
                  if (info != null) ...[
                    const SizedBox(height: 3),
                    Text('Surah ${info.name}', maxLines: 1, overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFD6E7DE), fontSize: 11)),
                    const SizedBox(height: 3),
                    Text(info.revelationLabel,
                      style: const TextStyle(color: Color(0xFFF5B800), fontSize: 11,
                        fontWeight: FontWeight.w700)),
                  ] else ...[
                    const SizedBox(height: 8),
                    const Icon(Icons.menu_book_rounded, color: Colors.white, size: 25),
                  ],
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
  String get _currentSurahNameBn => getBengaliSurahName(_currentSurahNumber);
  String get _currentSurahNameAr => _currentVerse.sourceSurahNameAr ?? widget.surah.nameAr;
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
              'Surah ${_surahInfo(_currentSurahNumber).name} · ${_surahInfo(_currentSurahNumber).revelationLabel}',
              style: TextStyle(fontSize: 11, color: onAppBar),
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
                      height: 112,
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
                          painter: _MosqueHeaderPainter(color: Colors.white.withOpacity(0.20)),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Align(
                              alignment: Alignment.bottomLeft,
                              child: Text(
                                _currentSurahNameAr,
                                textDirection: TextDirection.rtl,
                                style: const TextStyle(color: Colors.white, fontSize: 25, fontFamily: 'Amiri'),
                              ),
                            ),
                          ),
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
                            'বাংলা উচ্চারণ',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: secondaryPanelBackground,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: panelBorder),
                            ),
                            child: Image.network(
                              buildBengaliPronunciationImageUrl(
                                _currentSurahNumber,
                                verse.number,
                              ),
                              height: 58,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  Text(
                                'বাংলা উচ্চারণ দেখতে ইন্টারনেট সংযোগ প্রয়োজন।',
                                textAlign: TextAlign.center,
                                style: TextStyle(color: secondaryText),
                              ),
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'উচ্চারণের উৎস: Quran.gov.bd, Islamic Foundation Bangladesh (Quran.sayed.app)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: secondaryText,
                              fontSize: 10,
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
                          Center(
                            child: Material(
                              color: accent.withOpacity(isDark ? 0.22 : 0.10),
                              shape: const CircleBorder(),
                              child: InkWell(
                                customBorder: const CircleBorder(),
                                onTap: _audioLoading ? null : _toggleAudio,
                                child: SizedBox(
                                  width: 68,
                                  height: 68,
                                  child: Center(
                                    child: _audioLoading
                                        ? SizedBox(
                                            width: 26,
                                            height: 26,
                                            child: CircularProgressIndicator(strokeWidth: 2.5, color: accent),
                                          )
                                        : Icon(
                                            _playerState == PlayerState.playing
                                                ? Icons.pause_rounded
                                                : Icons.play_arrow_rounded,
                                            size: 38,
                                            color: accent,
                                          ),
                                  ),
                                ),
                              ),
                            ),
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
                  Row(
                    children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _currentIndex == 0 ? null : () => _goToVerse(_currentIndex - 1),
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('পূর্ববর্তী'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: primaryText,
                        side: BorderSide(color: panelBorder),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => setState(() => _completed = !_completed),
                      icon: Icon(_completed ? Icons.check_circle : Icons.circle_outlined),
                      label: Text(_completed ? 'সম্পন্ন' : 'পড়া হয়েছে'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: _completed ? accent : primaryText,
                        side: BorderSide(color: _completed ? accent : panelBorder),
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _currentIndex == total - 1 ? null : () => _goToVerse(_currentIndex + 1),
                      icon: const Icon(Icons.chevron_right),
                      label: const Text('পরবর্তী'),
                      style: FilledButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: onAppBar,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                      ),
                    ),
                  ),
                  ],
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
    final paint = Paint()..color = color;
    final baseY = size.height + 2;
    final centerX = size.width * 0.70;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(centerX - 43, baseY - 47, 86, 49), const Radius.circular(5)), paint);
    final dome = Path()..moveTo(centerX - 28, baseY - 47)..cubicTo(centerX - 26, baseY - 86, centerX + 26, baseY - 86, centerX + 28, baseY - 47)..close();
    canvas.drawPath(dome, paint);
    canvas.drawRect(Rect.fromLTWH(centerX - 2, baseY - 99, 4, 14), paint);
    canvas.drawCircle(Offset(centerX, baseY - 102), 3, paint);
    for (final x in [centerX - 57, centerX + 57]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 7, baseY - 75, 14, 77), const Radius.circular(3)), paint);
      final cap = Path()..moveTo(x - 9, baseY - 75)..lineTo(x, baseY - 94)..lineTo(x + 9, baseY - 75)..close();
      canvas.drawPath(cap, paint);
      canvas.drawRect(Rect.fromLTWH(x - 2, baseY - 106, 4, 12), paint);
      canvas.drawCircle(Offset(x, baseY - 109), 2.5, paint);
    }
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(centerX - 9, baseY - 28, 18, 30), const Radius.circular(9)), Paint()..color = color.withOpacity(0.55));
  }
  @override
  bool shouldRepaint(covariant _MosqueHeaderPainter oldDelegate) => oldDelegate.color != color;
}

class _SourceAttribution extends StatelessWidget {
  const _SourceAttribution();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.5,
        );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('তথ্যসূত্র ও স্বীকৃতি', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 6),
            Text(
              'আরবি পাঠ: Tanzil Quran Text (Uthmani, Version 1.1). Copyright © 2007-2021 Tanzil Project. CC BY 3.0. পাঠ অপরিবর্তিত রাখা হয়েছে।',
              style: style,
            ),
            const SizedBox(height: 6),
            Text(
              'বাংলা অনুবাদ ও টীকা: ড. আবূ বকর মুহাম্মাদ যাকারিয়া, সংস্করণ 1.1.1, QuranEnc.com. অনুবাদ ও টীকা অপরিবর্তিত রাখা হয়েছে।',
              style: style,
            ),
            const SizedBox(height: 8),
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: const EdgeInsets.only(bottom: 8),
              title: const Text('Tanzil-এর সম্পূর্ণ কপিরাইট ও ব্যবহারের শর্ত'),
              children: const [
                SelectableText(
                  'Tanzil Quran Text (Uthmani, Version 1.1)\\n'
                  'Copyright (C) 2007-2021 Tanzil Project\\n'
                  'License: Creative Commons Attribution 3.0\\n\\n'
                  'This copy of the Quran text is carefully produced, highly '
                  'verified and continuously monitored by a group of specialists '
                  'in Tanzil Project.\\n\\n'
                  'TERMS OF USE:\\n'
                  '- Permission is granted to copy and distribute verbatim copies '
                  'of this text, but CHANGING IT IS NOT ALLOWED.\\n'
                  '- This Quran text can be used in any website or application, '
                  'provided that its source (Tanzil Project) is clearly indicated, '
                  'and a link is made to tanzil.net to enable users to keep track '
                  'of changes.\\n'
                  '- This copyright notice shall be included in all verbatim '
                  'copies of the text, and shall be reproduced appropriately in '
                  'all files derived from or containing substantial portion of '
                  'this text.\\n'
                  'Please check updates at: http://tanzil.net/updates/',
                  style: TextStyle(height: 1.5),
                ),
              ],
            ),
            const Text(
              'QuranEnc-এর শর্ত: অনুবাদ ও টীকা অপরিবর্তিত রাখা, প্রকাশক ও সংস্করণ উল্লেখ, উৎসের সর্বশেষ সংস্করণ অনুসরণ এবং অনুপযুক্ত বিজ্ঞাপন পরিহার।',
            ),
            const SizedBox(height: 8),
            const SelectableText('https://tanzil.net'),
            const SelectableText('https://quranenc.com/bn/browse/bengali_zakaria'),
          ],
        ),
      ),
    );
  }
}
