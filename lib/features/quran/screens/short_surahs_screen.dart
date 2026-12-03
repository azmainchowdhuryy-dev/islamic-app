import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;

import '../../../core/database/app_database.dart';
import '../../settings/providers/settings_provider.dart';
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

/// Remove numeric QuranEnc footnote markers while preserving meaningful bracketed words.
String cleanQuranDisplayText(String value, {bool removeVersePrefix = false}) {
  var cleaned = value.replaceAll(RegExp(r'\[\s*[0-9٠-٩۰-۹০-৯]+\s*\]'), '');
  if (removeVersePrefix) {
    cleaned = cleaned.replaceFirst(RegExp(r'^\s*\(\s*[0-9٠-٩০-৯]+\s*\)\s*'), '');
  }
  cleaned = cleaned
      .replaceAllMapped(
        RegExp(r'(^|\n)\s*[-–—:]\s*'),
        (match) => match.group(1) ?? '',
      )
      .replaceAll(RegExp(r'[ \t]+'), ' ')
      .replaceAll(RegExp(r' *\n *'), '\n')
      .replaceAll(RegExp(r'\s+([,.;:!?।])'), r'$1');
  return cleaned.trim();
}

List<ShortSurahVerse> parseEnglishQuranEncTranslation(
  Map<String, dynamic> payload,
  int surahNumber,
) {
  if (surahNumber < 1 || surahNumber > 114) {
    throw RangeError.range(surahNumber, 1, 114, 'surahNumber');
  }
  final rows = payload['result'];
  if (rows is! List<dynamic> || rows.length != _allSurahs[surahNumber - 1].ayahCount) {
    throw FormatException('English translation has an unexpected ayah count for surah $surahNumber.');
  }
  final verses = <ShortSurahVerse>[];
  for (var index = 0; index < rows.length; index++) {
    final row = rows[index];
    if (row is! Map<String, dynamic>) {
      throw const FormatException('English translation contains an invalid ayah record.');
    }
    final ayahNumber = int.tryParse(row['aya']?.toString() ?? '');
    final translation = cleanQuranDisplayText(
      row['translation'] as String? ?? '',
      removeVersePrefix: true,
    );
    final notes = cleanQuranDisplayText(row['footnotes'] as String? ?? '');
    if (ayahNumber != index + 1 || translation.isEmpty) {
      final expectedAyah = index + 1;
      throw FormatException('English translation is incomplete or out of order at $surahNumber:$expectedAyah.');
    }
    verses.add(ShortSurahVerse(
      number: ayahNumber!,
      arabic: row['arabic_text'] as String? ?? '',
      translation: translation,
      translationNotes: notes,
    ));
  }
  return verses;
}

final Map<int, Future<List<ShortSurahVerse>>> _englishTranslationRequests = {};

Future<List<ShortSurahVerse>> _loadEnglishTranslationForSurah(int surahNumber) {
  final existing = _englishTranslationRequests[surahNumber];
  if (existing != null) return existing;
  final request = () async {
    String? cachedJson;
    try {
      cachedJson = await AppDatabase.instance.getCachedQuranTranslationJson(surahNumber, 'en');
    } catch (_) {
      // If local storage is temporarily unavailable, still try the online translation.
    }
    if (cachedJson != null) {
      try {
        return parseEnglishQuranEncTranslation(
          jsonDecode(cachedJson) as Map<String, dynamic>,
          surahNumber,
        );
      } catch (_) {
        // Replace a damaged cache with a fresh response.
      }
    }
    final uri = Uri.https('quranenc.com', '/api/v1/translation/sura/english_saheeh/$surahNumber');
    final response = await http.get(uri).timeout(const Duration(seconds: 25));
    if (response.statusCode != 200) {
      final statusCode = response.statusCode;
      throw HttpException('QuranEnc English translation returned HTTP $statusCode.');
    }
    final payload = jsonDecode(response.body) as Map<String, dynamic>;
    final verses = parseEnglishQuranEncTranslation(payload, surahNumber);
    try {
      await AppDatabase.instance.cacheQuranTranslationJson(surahNumber, 'en', payload);
    } catch (_) {
      // A cache write failure must not hide a valid online translation.
    }
    return verses;
  }();
  _englishTranslationRequests[surahNumber] = request;
  return request.catchError((Object error) {
    _englishTranslationRequests.remove(surahNumber);
    throw error;
  });
}

/// Aligns English translation and explanatory notes with Surah, Juz, and page entries.
Future<List<ShortSurahVerse>> loadEnglishVersesForSurah(ShortSurah surah) async {
  final sourceNumbers = surah.verses
      .map((verse) => verse.sourceSurahNumber ?? surah.number)
      .toSet()
      .toList(growable: false);
  final loaded = await Future.wait(sourceNumbers.map(_loadEnglishTranslationForSurah));
  final bySurah = <int, Map<int, ShortSurahVerse>>{};
  for (var index = 0; index < sourceNumbers.length; index++) {
    bySurah[sourceNumbers[index]] = {
      for (final verse in loaded[index]) verse.number: verse,
    };
  }
  return surah.verses.map((original) {
    final sourceNumber = original.sourceSurahNumber ?? surah.number;
    final english = bySurah[sourceNumber]?[original.number];
    if (english == null || english.translation.isEmpty) {
      throw FormatException('Missing English translation for ' + sourceNumber.toString() + ':' + original.number.toString() + '.');
    }
    return ShortSurahVerse(
      number: original.number,
      arabic: original.arabic,
      translation: english.translation,
      translationNotes: english.translationNotes,
      pronunciationBn: original.pronunciationBn,
      sourceSurahNumber: original.sourceSurahNumber,
      sourceSurahNameBn: original.sourceSurahNameBn,
      sourceSurahNameAr: original.sourceSurahNameAr,
    );
  }).toList(growable: false);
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
  String language = 'bn',
}) {
  final isEnglish = language == 'en';
  final numberText = toBengaliDigits(ayahNumber.toString());
  final ayahLabel = isEnglish ? 'Ayah' : 'আয়াত';
  final label = isEnglish ? 'English translation' : 'বাংলা অর্থ';
  final source = isEnglish
      ? 'Translation: Saheeh International, QuranEnc.com'
      : 'অনুবাদ: ড. আবূ বকর মুহাম্মাদ যাকারিয়া, QuranEnc.com (সংস্করণ 1.1.1)';
  final cleanTranslation = cleanQuranDisplayText(translation, removeVersePrefix: true);
  return '$surahName | $ayahLabel $numberText\n'
      '$arabic\n\n'
      '$label: $cleanTranslation\n\n'
      '$source\n'
      'Source: Noor: Prayer Times & Dua';
}

String toBengaliDigits(String value) {
  const digits = <String>['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return value.replaceAllMapped(RegExp(r'[0-9]'), (match) {
    return digits[int.parse(match.group(0)!)];
  });
}

String buildShortTafsir(String note, {int maxLength = 220}) {
  final plainText = cleanQuranDisplayText(note)
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (plainText.isEmpty) return '';
  if (plainText.length <= maxLength) return plainText;
  final excerpt = plainText.substring(0, maxLength);
  final sentenceEnd = excerpt.lastIndexOf(RegExp(r'[.!?।]'));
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

class ShortSurahDetailScreen extends ConsumerStatefulWidget {
  const ShortSurahDetailScreen({
    super.key,
    required this.surah,
    this.initialAyah = 1,
  });

  final ShortSurah surah;
  final int initialAyah;

  @override
  ConsumerState<ShortSurahDetailScreen> createState() => _ShortSurahDetailScreenState();
}

class _ShortSurahDetailScreenState extends ConsumerState<ShortSurahDetailScreen> with WidgetsBindingObserver {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _completed = false;
  bool _isBookmarked = false;
  bool _bookmarkLoading = false;
  bool _audioLoading = false;
  bool _autoPlayNextAyah = false;
  bool _showFullTafsir = false;
  String _language = 'bn';
  bool _translationLoading = false;
  bool _translationError = false;
  int _translationRequestId = 0;
  late List<ShortSurahVerse> _displayVerses;
  int _audioOperationId = 0;
  final AudioPlayer _audioPlayer = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  late final StreamSubscription<PlayerState> _playerStateSubscription;

  ShortSurahVerse get _currentVerse => _displayVerses[_currentIndex];
  int get _currentSurahNumber => _currentVerse.sourceSurahNumber ?? widget.surah.number;
  String get _currentSurahNameBn => _currentVerse.sourceSurahNameBn ?? widget.surah.nameBn;

  String get _currentSurahTitle {
    if (_language == 'bn') return _currentSurahNameBn;
    final divisionDigits = widget.surah.nameBn.replaceAll(RegExp(r'[^০-৯]'), '');
    if (widget.surah.nameBn.startsWith('জুজ ')) return 'Juz $divisionDigits';
    if (widget.surah.nameBn.startsWith('পৃষ্ঠা ')) return 'Page $divisionDigits';
    return _allSurahs[_currentSurahNumber - 1].name;
  }

  List<ShortSurahVerse> _emptyEnglishVerses() {
    return widget.surah.verses.map((verse) => ShortSurahVerse(
      number: verse.number,
      arabic: verse.arabic,
      translation: '',
      translationNotes: '',
      pronunciationBn: verse.pronunciationBn,
      sourceSurahNumber: verse.sourceSurahNumber,
      sourceSurahNameBn: verse.sourceSurahNameBn,
      sourceSurahNameAr: verse.sourceSurahNameAr,
    )).toList(growable: false);
  }

  void _changeLanguage(String language) {
    if (language == _language || !mounted) return;
    final requestId = ++_translationRequestId;
    setState(() {
      _language = language;
      _showFullTafsir = false;
      _translationError = false;
      _translationLoading = language == 'en';
      _displayVerses = language == 'en' ? _emptyEnglishVerses() : widget.surah.verses;
    });
    if (language == 'en') _loadEnglishTranslations(requestId);
  }

  Future<void> _loadEnglishTranslations([int? requestId]) async {
    final token = requestId ?? ++_translationRequestId;
    try {
      final verses = await loadEnglishVersesForSurah(widget.surah);
      if (!mounted || token != _translationRequestId || _language != 'en') return;
      setState(() {
        _displayVerses = verses;
        _translationLoading = false;
        _translationError = false;
      });
    } catch (_) {
      if (!mounted || token != _translationRequestId || _language != 'en') return;
      setState(() {
        _translationLoading = false;
        _translationError = true;
      });
    }
  }
  String get _bookmarkId => '$_currentSurahNumber:${_currentVerse.number}';
  String get _audioUrl => buildAyahAudioUrl(_currentSurahNumber, _currentVerse.number);

  @override
  void initState() {
    super.initState();
    _language = ref.read(settingsProvider).lang;
    _displayVerses = _language == 'en' ? _emptyEnglishVerses() : widget.surah.verses;
    _translationLoading = _language == 'en';
    WidgetsBinding.instance.addObserver(this);
    _currentIndex = (widget.initialAyah - 1)
        .clamp(0, widget.surah.verses.length - 1)
        .toInt();
    _pageController = PageController(initialPage: _currentIndex);
    _loadBookmark();
    if (_language == 'en') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadEnglishTranslations();
      });
    }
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
      surahName: _currentSurahTitle,
      ayahNumber: verse.number,
      arabic: verse.arabic,
      translation: verse.translation,
      language: _language,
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
    ref.listen<String>(
      settingsProvider.select((state) => state.lang),
      (previous, next) => _changeLanguage(next),
    );
    final selectedLanguage = ref.watch(settingsProvider.select((state) => state.lang));
    final isEnglish = selectedLanguage == 'en';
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
              _currentSurahTitle,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              isEnglish ? '$total Ayahs' : '${toBengaliDigits(total.toString())} আয়াত',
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
                final verse = _displayVerses[index];
                final shortTafsir = buildShortTafsir(verse.translationNotes);
                return ListView(
                  key: ValueKey('${widget.surah.number}-${verse.sourceSurahNumber ?? widget.surah.number}-$index'),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
                  children: [
                    Container(
                      height: 176,
                      margin: const EdgeInsets.only(bottom: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF06151D).withOpacity(0.25),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: CustomPaint(
                          key: const Key('surah_night_illustration'),
                          painter: const _MosqueHeaderPainter(),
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
                            isEnglish ? 'English translation' : 'বাংলা অর্থ',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            verse.translation.isNotEmpty
                                ? cleanQuranDisplayText(verse.translation, removeVersePrefix: true)
                                : (_translationLoading
                                    ? 'Loading English translation...'
                                    : (_translationError
                                        ? 'English translation could not be loaded. Connect to the internet and reopen this Surah.'
                                        : '')),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: primaryText, fontSize: 23, height: 1.8, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    if (shortTafsir.isNotEmpty || (_language == 'en' && (_translationLoading || _translationError))) ...[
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
                                  _language == 'en' ? 'Brief Tafsir' : 'সংক্ষিপ্ত তাফসির',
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
                              shortTafsir.isNotEmpty
                                  ? (_language == 'bn' ? toBengaliDigits(shortTafsir) : shortTafsir)
                                  : (_translationLoading
                                      ? 'Loading English tafsir...'
                                      : 'English tafsir could not be loaded.'),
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
                                        _language == 'en' ? 'Detailed Tafsir & Notes' : 'বিস্তারিত তাফসির ও টীকা',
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
                                      cleanQuranDisplayText(verse.translationNotes),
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
  const _MosqueHeaderPainter();
  static const _top = Color(0xFF020B1A);
  static const _middle = Color(0xFF0B4A52);
  static const _horizon = Color(0xFF1A8A87);
  static const _black = Color(0xFF000000);
  static const _dune = Color(0xFF14262F);
  static const _teal = Color(0xFF58D8CF);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final sx = size.width / 360;
    final sy = size.height / 176;
    double x(double v) => v * sx;
    double y(double v) => v * sy;
    Offset pt(double a, double b) => Offset(x(a), y(b));
    final bounds = Offset.zero & size;
    canvas.drawRect(bounds, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_top, _middle, _horizon],
      stops: [0, 0.66, 1],
    ).createShader(bounds));
    canvas.drawRect(bounds, Paint()..shader = RadialGradient(
      center: const Alignment(0.42, 0.74),
      radius: 0.78,
      colors: [_horizon.withOpacity(0.52), _middle.withOpacity(0.18), Colors.transparent],
      stops: const [0, 0.52, 1],
    ).createShader(bounds));

    final mountains = Path()
      ..moveTo(0, y(123))..lineTo(x(28), y(108))..lineTo(x(48), y(116))
      ..lineTo(x(76), y(101))..lineTo(x(102), y(119))..lineTo(x(136), y(105))
      ..lineTo(x(168), y(122))..lineTo(x(204), y(108))..lineTo(x(230), y(121))
      ..lineTo(x(264), y(104))..lineTo(x(292), y(118))..lineTo(x(326), y(103))
      ..lineTo(x(360), y(121))..lineTo(x(360), y(150))..lineTo(0, y(150))..close();
    canvas.drawPath(mountains, Paint()
      ..color = const Color(0xFF17414A).withOpacity(0.55)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, x(3)));

    canvas.drawCircle(pt(58, 43), x(48), Paint()..shader = RadialGradient(
      colors: [const Color(0xFF6DE1D7).withOpacity(0.27),
        const Color(0xFF4BBDBA).withOpacity(0.12), Colors.transparent],
    ).createShader(Rect.fromCircle(center: pt(58, 43), radius: x(48))));
    final moon = Path.combine(PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: pt(55, 39), radius: x(19))),
      Path()..addOval(Rect.fromCircle(center: pt(65, 31), radius: x(17.5))));
    canvas.drawPath(moon, Paint()..color = Colors.white);

    const stars = <(double, double, double, bool)>[
      (18,22,1.4,false),(102,17,1.5,true),(130,36,1.2,false),(154,16,1.7,true),
      (183,31,1.0,false),(207,14,1.3,true),(238,26,1.5,false),(265,14,1.0,false),
      (291,34,1.7,true),(321,19,1.2,false),(344,44,1.4,true),(19,69,1.1,true),
      (92,60,1.0,false),(116,77,1.3,true),(147,57,1.0,false),(176,70,1.4,true),
      (198,55,1.1,false),(340,76,1.1,false),(160,91,0.9,true),(112,101,0.8,false),
      (24,92,1.1,false),(190,96,0.9,true),(350,105,0.8,false),(301,57,0.9,false),
    ];
    for (final star in stars) {
      final starColor = star.$4 ? const Color(0xFFE9E1CE) : Colors.white;
      canvas.drawCircle(pt(star.$1, star.$2), x(star.$3),
        Paint()..color = starColor.withOpacity(star.$3 > 1.3 ? 0.88 : 0.68));
    }
    for (final spark in [(128.0,23.0),(214.0,40.0),(288.0,82.0)]) {
      final c = pt(spark.$1, spark.$2);
      final paint = Paint()..color = const Color(0xFFE9E1CE).withOpacity(0.62)..strokeWidth = x(0.7);
      canvas.drawLine(c.translate(0,-y(3)),c.translate(0,y(3)),paint);
      canvas.drawLine(c.translate(-x(2.5),0),c.translate(x(2.5),0),paint);
    }

    _drawPalm(canvas, pt, 34, 154, 103, 0.92, x, y);
    _drawPalm(canvas, pt, 86, 157, 117, 0.68, x, y);

    final mosque = Paint()..color = _black;
    final windowLight = Paint()..color = _teal.withOpacity(0.84);
    _drawMinaret(canvas,pt,218,43,164,true,x,y,mosque);
    _drawMinaret(canvas,pt,245,73,164,false,x,y,mosque);
    _drawMinaret(canvas,pt,319,73,164,false,x,y,mosque);
    _drawMinaret(canvas,pt,345,43,164,true,x,y,mosque);

    final building = Path()..moveTo(x(228),y(118))..lineTo(x(228),y(164))
      ..lineTo(x(340),y(164))..lineTo(x(340),y(118))..close();
    canvas.drawPath(building,mosque);
    final dome1 = Path()..moveTo(x(235),y(120))
      ..cubicTo(x(236),y(100),x(264),y(100),x(265),y(120))..close();
    final dome2 = Path()..moveTo(x(252),y(119))
      ..cubicTo(x(253),y(73),x(314),y(73),x(315),y(119))..close();
    final dome3 = Path()..moveTo(x(303),y(120))
      ..cubicTo(x(304),y(100),x(332),y(100),x(333),y(120))..close();
    canvas.drawPath(dome1,mosque);canvas.drawPath(dome2,mosque);canvas.drawPath(dome3,mosque);
    _drawCrescent(canvas,pt(250,98),x(4.2));
    _drawCrescent(canvas,pt(284,65),x(5.2));
    _drawCrescent(canvas,pt(319,98),x(4.2));

    for (final wx in [239.0,260.0,309.0,330.0]) {
      final arch = Path()..moveTo(x(wx-4),y(132))..lineTo(x(wx-4),y(145))
        ..quadraticBezierTo(x(wx),y(139),x(wx+4),y(145))
        ..lineTo(x(wx+4),y(132))..quadraticBezierTo(x(wx),y(125),x(wx-4),y(132))..close();
      canvas.drawPath(arch,windowLight);
    }
    final entrance = Path()..moveTo(x(272),y(164))..lineTo(x(272),y(139))
      ..cubicTo(x(272),y(124),x(297),y(124),x(297),y(139))
      ..lineTo(x(297),y(164))..close();
    canvas.drawPath(entrance,Paint()..color=_teal.withOpacity(0.48));
    canvas.drawPath(entrance,Paint()..color=_teal.withOpacity(0.8)
      ..style=PaintingStyle.stroke..strokeWidth=x(1.2));
    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromLTRB(x(278),y(144),x(291),y(164)),Radius.circular(x(3))),
      Paint()..color=const Color(0xFF031C22));

    final backDune = Path()..moveTo(0,y(145))
      ..cubicTo(x(64),y(128),x(103),y(146),x(151),y(151))
      ..cubicTo(x(204),y(156),x(231),y(143),x(270),y(146))
      ..cubicTo(x(311),y(148),x(335),y(137),x(360),y(143))
      ..lineTo(x(360),y(176))..lineTo(0,y(176))..close();
    canvas.drawPath(backDune,Paint()..color=const Color(0xFF10232C));
    final frontDune = Path()..moveTo(0,y(158))
      ..cubicTo(x(72),y(145),x(109),y(169),x(177),y(165))
      ..cubicTo(x(253),y(159),x(291),y(150),x(360),y(159))
      ..lineTo(x(360),y(176))..lineTo(0,y(176))..close();
    canvas.drawPath(frontDune,Paint()..color=_dune);
  }

  void _drawPalm(Canvas canvas, Offset Function(double,double) pt,
      double trunkX,double baseY,double crownY,double scale,
      double Function(double) x,double Function(double) y) {
    final trunkPaint=Paint()..color=_black..style=PaintingStyle.stroke
      ..strokeWidth=x(4.2*scale)..strokeCap=StrokeCap.round;
    final trunk=Path()..moveTo(x(trunkX+3*scale),y(baseY))
      ..cubicTo(x(trunkX+10*scale),y(crownY+28*scale),
        x(trunkX-2*scale),y(crownY+12*scale),x(trunkX),y(crownY));
    canvas.drawPath(trunk,trunkPaint);
    final crown=pt(trunkX,crownY);
    final leafPaint=Paint()..color=_black..style=PaintingStyle.stroke
      ..strokeWidth=x(3.1*scale)..strokeCap=StrokeCap.round;
    const leaves=< (double,double,double,double)>[
      (-29,-12,-18,-31),(-24,3,-34,-8),(-15,-7,-10,-27),
      (14,-9,25,-28),(24,2,36,-8),(18,10,30,7),(-6,-12,-4,-34),(7,-10,10,-33),
    ];
    for(final d in leaves){
      final leaf=Path()..moveTo(crown.dx,crown.dy)
        ..quadraticBezierTo(crown.dx+x(d.$1*scale),crown.dy+y(d.$2*scale),
          crown.dx+x(d.$3*scale),crown.dy+y(d.$4*scale));
      canvas.drawPath(leaf,leafPaint);
    }
  }

  void _drawMinaret(Canvas canvas,Offset Function(double,double) pt,
      double cx,double top,double bottom,bool tall,double Function(double) x,
      double Function(double) y,Paint fill) {
    final width=tall?6.5:5.2;
    final shaft=Rect.fromLTRB(x(cx-width/2),y(top+15),x(cx+width/2),y(bottom));
    canvas.drawRRect(RRect.fromRectAndRadius(shaft,Radius.circular(x(2))),fill);
    final cap=Path()..moveTo(x(cx-width),y(top+16))..lineTo(x(cx),y(top))
      ..lineTo(x(cx+width),y(top+16))..close();
    canvas.drawPath(cap,fill);
    canvas.drawRRect(RRect.fromRectAndRadius(
      Rect.fromLTRB(x(cx-width-3),y(top+24),x(cx+width+3),y(top+28)),
      Radius.circular(x(1.5))),fill);
    canvas.drawCircle(pt(cx,top-2),x(1.8),fill);
    canvas.drawRect(Rect.fromLTRB(x(cx-0.7),y(top-8),x(cx+0.7),y(top-1)),fill);
  }

  void _drawCrescent(Canvas canvas,Offset center,double radius) {
    final path=Path.combine(PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center:center,radius:radius)),
      Path()..addOval(Rect.fromCircle(
        center:center.translate(radius*0.43,-radius*0.23),radius:radius*0.86)));
    canvas.drawPath(path,Paint()..color=const Color(0xFFF9F9F4));
  }

  @override
  bool shouldRepaint(covariant _MosqueHeaderPainter oldDelegate)=>false;
}
