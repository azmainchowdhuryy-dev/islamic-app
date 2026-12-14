import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/quran_streak_dialog.dart';
import '../../../shared/widgets/noor_emerald_style.dart';

import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/database/app_database.dart';
import '../../settings/services/quran_activity_tracker.dart';
import '../services/surah_audio_download_service.dart';

class ShortSurahVerse {
  const ShortSurahVerse({
    required this.number,
    required this.arabic,
    required this.translation,
    required this.translationNotes,
    this.sourceSurahNumber,
    this.sourceSurahNameBn,
    this.sourceSurahNameAr,
    this.translationEn,
    this.translationNotesEn,
  });

  final int number;
  final String arabic;
  final String translation;
  final String translationNotes;
  final String? translationEn;
  final String? translationNotesEn;
  final int? sourceSurahNumber;
  final String? sourceSurahNameBn;
  final String? sourceSurahNameAr;

  factory ShortSurahVerse.fromJson(Map<String, dynamic> json) {
    return ShortSurahVerse(
      number: json['number'] as int,
      arabic: json['arabic'] as String,
      translation: json['translation'] as String,
      translationNotes: json['translation_notes'] as String? ?? '',
      translationEn: json['translation_en'] as String?,
      translationNotesEn: json['translation_notes_en'] as String?,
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
        verses.asMap().entries.any(
          (entry) => entry.value.number != entry.key + 1,
        )) {
      throw FormatException(
        'Invalid ayah sequence for surah ${json['number']}',
      );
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
    'verses': verses
        .map(
          (verse) => {
            'number': verse.number,
            'arabic': verse.arabic,
            'translation': verse.translation,
            'translation_notes': verse.translationNotes,
            if (verse.translationEn != null)
              'translation_en': verse.translationEn,
            if (verse.translationNotesEn != null)
              'translation_notes_en': verse.translationNotesEn,
            if (verse.sourceSurahNumber != null)
              'source_surah_number': verse.sourceSurahNumber,
            if (verse.sourceSurahNameBn != null)
              'source_surah_name_bn': verse.sourceSurahNameBn,
            if (verse.sourceSurahNameAr != null)
              'source_surah_name_ar': verse.sourceSurahNameAr,
          },
        )
        .toList(growable: false),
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
      http
          .get(
            Uri.https('quranenc.com', '/api/v1/translations/sowar_names', {
              'iso_code': 'ar',
            }),
          )
          .timeout(const Duration(seconds: 20)),
      http
          .get(
            Uri.https('quranenc.com', '/api/v1/translations/sowar_names', {
              'iso_code': 'bn',
            }),
          )
          .timeout(const Duration(seconds: 20)),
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
  bool includeEnglish = false,
}) async {
  for (var index = 0; index < _allSurahs.length; index++) {
    final surah = await loadSurahByNumber(_allSurahs[index].number);
    if (includeEnglish) await loadEnglishTranslationForSurah(surah);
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
      final surah = ShortSurah.fromJson(cached);
      if (surah.number != number ||
          surah.ayahCount != _allSurahs[number - 1].ayahCount ||
          surah.verses.any(
            (verse) =>
                verse.arabic.trim().isEmpty || verse.translation.trim().isEmpty,
          )) {
        throw FormatException('Invalid cached Quran text for surah $number.');
      }
      return surah;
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

  final verses = rows
      .map((item) {
        final row = item as Map<String, dynamic>;
        if (int.tryParse(row['sura'].toString()) != number) {
          throw FormatException(
            'QuranEnc returned the wrong surah for $number.',
          );
        }
        return ShortSurahVerse(
          number: int.parse(row['aya'].toString()),
          arabic: row['arabic_text'] as String? ?? '',
          translation: row['translation'] as String? ?? '',
          translationNotes: row['footnotes'] as String? ?? '',
        );
      })
      .toList(growable: false);

  if (verses.length != _allSurahs[number - 1].ayahCount ||
      verses.asMap().entries.any(
        (entry) =>
            entry.value.number != entry.key + 1 ||
            entry.value.arabic.trim().isEmpty ||
            entry.value.translation.trim().isEmpty,
      )) {
    throw FormatException(
      'Incomplete or invalid QuranEnc data for surah $number.',
    );
  }

  final localizedNames = await _loadLocalizedSurahNames();
  final arabicName = localizedNames.arabic[number.toString()] as String?;
  final bengaliName = localizedNames.bengali[number.toString()] as String?;
  if (arabicName == null ||
      arabicName.trim().isEmpty ||
      bengaliName == null ||
      bengaliName.trim().isEmpty) {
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

Future<ShortSurah> loadEnglishTranslationForSurah(ShortSurah surah) async {
  if (surah.verses.every(
    (v) => v.translationEn != null && v.translationEn!.trim().isNotEmpty,
  ))
    return surah;
  final cache = <int, Map<String, String>>{};
  final cachedJson = await AppDatabase.instance.getCachedSurahJson(
    surah.number,
  );
  if (cachedJson != null) {
    try {
      final rows =
          (jsonDecode(cachedJson) as Map<String, dynamic>)['verses']
              as List<dynamic>;
      for (final item in rows) {
        final row = item as Map<String, dynamic>;
        final t = row['translation_en'] as String?;
        if (t != null && t.trim().isNotEmpty)
          cache[row['number'] as int] = {
            'translation': t,
            'notes': row['translation_notes_en'] as String? ?? '',
          };
      }
    } catch (_) {
      cache.clear();
    }
  }
  if (surah.verses.any((v) => !cache.containsKey(v.number))) {
    final response = await http
        .get(
          Uri.https(
            'quranenc.com',
            '/api/v1/translation/sura/english_saheeh/${surah.number}',
          ),
          headers: const {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 25));
    if (response.statusCode != 200)
      throw HttpException(
        'QuranEnc English translation returned HTTP ${response.statusCode}',
      );
    final rows =
        (jsonDecode(response.body) as Map<String, dynamic>)['result']
            as List<dynamic>;
    if (rows.length != surah.ayahCount)
      throw FormatException(
        'Incomplete English translation for surah ${surah.number}.',
      );
    final fetched = <int, Map<String, String>>{};
    for (final item in rows) {
      final row = item as Map<String, dynamic>;
      final ayah = int.parse(row['aya'].toString());
      final translation = row['translation'] as String? ?? '';
      if (int.tryParse(row['sura'].toString()) != surah.number ||
          ayah < 1 ||
          ayah > surah.ayahCount ||
          fetched.containsKey(ayah) ||
          translation.trim().isEmpty) {
        throw FormatException(
          'Invalid English translation at ${surah.number}:$ayah.',
        );
      }
      fetched[ayah] = {
        'translation': translation,
        'notes': row['footnotes'] as String? ?? '',
      };
    }
    cache.addAll(fetched);
  }
  final verses = surah.verses
      .map((v) {
        final en = cache[v.number];
        if (en == null || en['translation'] == null)
          throw FormatException(
            'Missing English translation at ${surah.number}:${v.number}.',
          );
        return ShortSurahVerse(
          number: v.number,
          arabic: v.arabic,
          translation: v.translation,
          translationNotes: v.translationNotes,
          translationEn: en['translation'],
          translationNotesEn: en['notes'] ?? '',
          sourceSurahNumber: v.sourceSurahNumber,
          sourceSurahNameBn: v.sourceSurahNameBn,
          sourceSurahNameAr: v.sourceSurahNameAr,
        );
      })
      .toList(growable: false);
  final updated = ShortSurah(
    number: surah.number,
    nameBn: surah.nameBn,
    nameAr: surah.nameAr,
    ayahCount: surah.ayahCount,
    verses: verses,
  );
  await AppDatabase.instance.cacheSurahJson(surah.number, updated.toJson());
  return updated;
}

/// An unavailable translation must not block reading saved Arabic text.
Future<ShortSurah> withEnglishIfAvailable(
  ShortSurah surah, {
  Future<ShortSurah> Function(ShortSurah) load = loadEnglishTranslationForSurah,
}) async {
  try {
    return await load(surah);
  } catch (_) {
    return surah;
  }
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
    throw const FormatException(
      'Short surah dataset has an unexpected number of surahs.',
    );
  }
  for (var index = 0; index < surahs.length; index++) {
    final surah = surahs[index];
    final expectedNumber = expectedNumbers[index];
    if (surah.number != expectedNumber ||
        surah.ayahCount != expectedAyahCounts[expectedNumber] ||
        surah.verses.any(
          (verse) =>
              verse.arabic.trim().isEmpty || verse.translation.trim().isEmpty,
        )) {
      throw FormatException(
        'Short surah dataset failed validation at surah $expectedNumber.',
      );
    }
  }
  return surahs;
}

String buildAyahAudioUrl(int surahNumber, int ayahNumber) {
  final surah = surahNumber.toString().padLeft(3, '0');
  final ayah = ayahNumber.toString().padLeft(3, '0');
  return 'https://verses.quran.foundation/Alafasy/mp3/$surah$ayah.mp3';
}

String buildAyahShareText({
  required String surahName,
  required int ayahNumber,
  int? surahNumber,
  required String arabic,
  required String translation,
  bool isEnglish = false,
  bool isEnglishSummary = false,
  bool useBengaliTranslation = false,
}) {
  final ayahLabel =
      isEnglish
          ? 'Ayah $ayahNumber'
          : 'আয়াত ${toBengaliDigits(ayahNumber.toString())}';
  final verseRef = surahNumber == null ? '' : ' ($surahNumber:$ayahNumber)';
  final meaningLabel =
      useBengaliTranslation
          ? 'Bengali meaning'
          : isEnglishSummary
          ? 'Concise English meaning'
          : isEnglish
          ? 'English meaning'
          : 'বাংলা অর্থ';
  final attribution =
      useBengaliTranslation
          ? 'Bengali translation: Dr. Abu Bakr Muhammad Zakaria, QuranEnc.com'
          : isEnglishSummary
          ? 'Meaning: Noori daily ayah summary'
          : isEnglish
          ? 'Translation: Saheeh International, Noor International Center, QuranEnc.com (version 1.1.2)'
          : 'অনুবাদ: ড. আবূ বকর মুহাম্মাদ যাকারিয়া, QuranEnc.com (সংস্করণ 1.1.1)';
  return '$surahName | $ayahLabel$verseRef\n$arabic\n\n$meaningLabel: $translation\n\n$attribution\n${isEnglish ? 'Shared via' : 'শেয়ার করা হয়েছে'}: ${isEnglish ? 'Noori: Quran & Prayer Times' : 'নূরী: কুরআন ও নামাজের সময়'}';
}

String toBengaliDigits(String value) {
  const digits = <String>['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return value.replaceAllMapped(RegExp(r'[0-9]'), (match) {
    return digits[int.parse(match.group(0)!)];
  });
}

String buildShortTafsir(String note, {int maxLength = 220}) {
  final plainText =
      note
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
          style:
              isBold
                  ? baseStyle?.copyWith(fontWeight: FontWeight.bold)
                  : baseStyle,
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
        style:
            isBold
                ? baseStyle?.copyWith(fontWeight: FontWeight.bold)
                : baseStyle,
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
  return Uri.https('api.quran.com', '/api/v4/verses/by_${segment}/$number', {
    'fields': 'chapter_id,verse_key',
    'per_page': '50',
    'page': '$page',
  });
}

List<int> parseQuranVerseKey(String verseKey) {
  final parts = verseKey.split(':');
  if (parts.length != 2) {
    throw const FormatException('Invalid Quran verse key.');
  }
  final surah = int.tryParse(parts[0]);
  final ayah = int.tryParse(parts[1]);
  if (surah == null ||
      ayah == null ||
      surah < 1 ||
      surah > 114 ||
      ayah < 1 ||
      ayah > _surahInfo(surah).ayahCount) {
    throw const FormatException('Invalid Quran verse key.');
  }
  return [surah, ayah];
}

/// Uses bundled Tanzil reference metadata (no Quran.com request).
Future<List<(int, int)>> loadQuranDivisionLocations({
  required bool isJuz,
  required int number,
}) async {
  final key = isJuz ? 'juzs' : 'pages';
  final maximum = isJuz ? 30 : 604;
  if (number < 1 || number > maximum) {
    throw RangeError.range(number, 1, maximum, 'number');
  }
  final chunks = await (_quranDivisions ??= _loadQuranDivisionOffsets());
  final starts = chunks[key]!;
  final start = starts[number - 1];
  final end = number == starts.length ? _quranAyahCount : starts[number];
  final locations = <(int, int)>[];
  var firstOffset = 0;
  for (final chapter in _allSurahs) {
    final nextOffset = firstOffset + chapter.ayahCount;
    if (firstOffset >= end) break;
    if (nextOffset > start) {
      for (
        var index = math.max(start, firstOffset);
        index < math.min(end, nextOffset);
        index++
      ) {
        locations.add((chapter.number, index - firstOffset + 1));
      }
    }
    firstOffset = nextOffset;
  }
  if (locations.length != end - start) {
    throw const FormatException('Incomplete Quran division.');
  }
  return locations;
}

const _quranAyahCount = 6236;
Future<Map<String, List<int>>>? _quranDivisions;

Future<Map<String, List<int>>> _loadQuranDivisionOffsets() async {
  final raw = await rootBundle.loadString(
    'assets/data/quran_division_offsets.json',
  );
  final decoded = jsonDecode(raw) as Map<String, dynamic>;
  final divisions = <String, List<int>>{};
  for (final entry in const {'juzs': 30, 'pages': 604}.entries) {
    final values = (decoded[entry.key] as List<dynamic>).cast<int>();
    if (values.length != entry.value || values.first != 0) {
      throw const FormatException('Invalid Quran division offsets.');
    }
    for (var i = 1; i < values.length; i++) {
      if (values[i] <= values[i - 1] || values[i] >= _quranAyahCount) {
        throw const FormatException('Out-of-order Quran division offsets.');
      }
    }
    divisions[entry.key] = values;
  }
  return divisions;
}

class ShortSurahsScreen extends StatefulWidget {
  final bool backActive;
  final VoidCallback? onRootBack;

  const ShortSurahsScreen({super.key, this.backActive = true, this.onRootBack});
  @override
  State<ShortSurahsScreen> createState() => _ShortSurahsScreenState();
}

enum _QuranBrowseTab { surah, juz, page }

class _SurahInfo {
  const _SurahInfo(this.number, this.name, this.ayahCount);
  final int number;
  final String name;
  final int ayahCount;

  String get nameBn => _canonicalBengaliSurahNames[number] ?? name;
  String get displayName => 'Surah $name';
  String get displayNameBn => 'সূরা $nameBn';
  bool get isMadani => _madaniSurahNumbers.contains(number);
  String get revelationBn => isMadani ? 'মাদানি' : 'মাক্কি';
  String get revelationEn => isMadani ? 'Madani' : 'Makki';
}

// Standard Bengali spellings are kept locally so names do not change with
// network responses. In particular, Al-Fatihah is written as "আল ফাতিহা".
const Map<int, String> _canonicalBengaliSurahNames = {
  1: 'আল ফাতিহা',
  2: 'আল বাকারা',
  3: 'আল ইমরান',
  4: 'আন নিসা',
  5: 'আল মায়িদাহ',
  6: 'আল আনআম',
  7: 'আল আরাফ',
  8: 'আল আনফাল',
  9: 'আত তাওবাহ',
  10: 'ইউনুস',
  11: 'হুদ',
  12: 'ইউসুফ',
  13: 'আর রাদ',
  14: 'ইবরাহিম',
  15: 'আল হিজর',
  16: 'আন নাহল',
  17: 'আল ইসরা',
  18: 'আল কাহফ',
  19: 'মারইয়াম',
  20: 'ত্বা-হা',
  21: 'আল আম্বিয়া',
  22: 'আল হাজ্জ',
  23: 'আল মুমিনুন',
  24: 'আন নূর',
  25: 'আল ফুরকান',
  26: 'আশ শুআরা',
  27: 'আন নমল',
  28: 'আল কাসাস',
  29: 'আল আনকাবুত',
  30: 'আর রূম',
  31: 'লুকমান',
  32: 'আস সাজদাহ',
  33: 'আল আহযাব',
  34: 'সাবা',
  35: 'ফাতির',
  36: 'ইয়া-সিন',
  37: 'আস সাফফাত',
  38: 'সোয়াদ',
  39: 'আয যুমার',
  40: 'গাফির',
  41: 'ফুসসিলাত',
  42: 'আশ শূরা',
  43: 'আয যুখরুফ',
  44: 'আদ দুখান',
  45: 'আল জাসিয়াহ',
  46: 'আল আহকাফ',
  47: 'মুহাম্মাদ',
  48: 'আল ফাতহ',
  49: 'আল হুজুরাত',
  50: 'ক্বাফ',
  51: 'আয যারিয়াত',
  52: 'আত তূর',
  53: 'আন নাজম',
  54: 'আল কামার',
  55: 'আর রহমান',
  56: 'আল ওয়াকিয়াহ',
  57: 'আল হাদিদ',
  58: 'আল মুজাদালাহ',
  59: 'আল হাশর',
  60: 'আল মুমতাহিনাহ',
  61: 'আস সফ',
  62: 'আল জুমুআহ',
  63: 'আল মুনাফিকুন',
  64: 'আত তাগাবুন',
  65: 'আত তালাক',
  66: 'আত তাহরিম',
  67: 'আল মুলক',
  68: 'আল কলম',
  69: 'আল হাক্কাহ',
  70: 'আল মাআরিজ',
  71: 'নূহ',
  72: 'আল জিন',
  73: 'আল মুযযাম্মিল',
  74: 'আল মুদ্দাসসির',
  75: 'আল কিয়ামাহ',
  76: 'আল ইনসান',
  77: 'আল মুরসালাত',
  78: 'আন নাবা',
  79: 'আন নাযিআত',
  80: 'আবাসা',
  81: 'আত তাকভির',
  82: 'আল ইনফিতার',
  83: 'আল মুতাফফিফিন',
  84: 'আল ইনশিকাক',
  85: 'আল বুরুজ',
  86: 'আত তারিক',
  87: 'আল আ\'লা',
  88: 'আল গাশিয়াহ',
  89: 'আল ফজর',
  90: 'আল বালাদ',
  91: 'আশ শামস',
  92: 'আল লাইল',
  93: 'আদ দুহা',
  94: 'আশ শারহ',
  95: 'আত তিন',
  96: 'আল আলাক',
  97: 'আল কদর',
  98: 'আল বাইয়িনাহ',
  99: 'আয যিলযাল',
  100: 'আল আদিয়াত',
  101: 'আল কারিআহ',
  102: 'আত তাকাসুর',
  103: 'আল আসর',
  104: 'আল হুমাযাহ',
  105: 'আল ফিল',
  106: 'কুরাইশ',
  107: 'আল মাউন',
  108: 'আল কাউসার',
  109: 'আল কাফিরুন',
  110: 'আন নাসর',
  111: 'আল মাসাদ',
  112: 'আল ইখলাস',
  113: 'আল ফালাক',
  114: 'আন নাস',
};

// Revelation-place classification follows the commonly used 86 Makki /
// 28 Madani chapter classification. A few individual ayahs may differ.
const Set<int> _madaniSurahNumbers = {
  2,
  3,
  4,
  5,
  8,
  9,
  13,
  22,
  24,
  33,
  47,
  48,
  49,
  57,
  58,
  59,
  60,
  61,
  62,
  63,
  64,
  65,
  66,
  76,
  83,
  98,
  99,
  110,
};

const List<_SurahInfo> _allSurahs = [
  _SurahInfo(1, 'Al-Fatihah', 7),
  _SurahInfo(2, 'Al-Baqarah', 286),
  _SurahInfo(3, 'Al-Imran', 200),
  _SurahInfo(4, 'An-Nisa', 176),
  _SurahInfo(5, 'Al-Maidah', 120),
  _SurahInfo(6, 'Al-Anam', 165),
  _SurahInfo(7, 'Al-Araf', 206),
  _SurahInfo(8, 'Al-Anfal', 75),
  _SurahInfo(9, 'At-Tawbah', 129),
  _SurahInfo(10, 'Yunus', 109),
  _SurahInfo(11, 'Hud', 123),
  _SurahInfo(12, 'Yusuf', 111),
  _SurahInfo(13, 'Ar-Rad', 43),
  _SurahInfo(14, 'Ibrahim', 52),
  _SurahInfo(15, 'Al-Hijr', 99),
  _SurahInfo(16, 'An-Nahl', 128),
  _SurahInfo(17, 'Al-Isra', 111),
  _SurahInfo(18, 'Al-Kahf', 110),
  _SurahInfo(19, 'Maryam', 98),
  _SurahInfo(20, 'Ta-Ha', 135),
  _SurahInfo(21, 'Al-Anbiya', 112),
  _SurahInfo(22, 'Al-Hajj', 78),
  _SurahInfo(23, 'Al-Muminun', 118),
  _SurahInfo(24, 'An-Nur', 64),
  _SurahInfo(25, 'Al-Furqan', 77),
  _SurahInfo(26, 'Ash-Shuara', 227),
  _SurahInfo(27, 'An-Naml', 93),
  _SurahInfo(28, 'Al-Qasas', 88),
  _SurahInfo(29, 'Al-Ankabut', 69),
  _SurahInfo(30, 'Ar-Rum', 60),
  _SurahInfo(31, 'Luqman', 34),
  _SurahInfo(32, 'As-Sajdah', 30),
  _SurahInfo(33, 'Al-Ahzab', 73),
  _SurahInfo(34, 'Saba', 54),
  _SurahInfo(35, 'Fatir', 45),
  _SurahInfo(36, 'Ya-Sin', 83),
  _SurahInfo(37, 'As-Saffat', 182),
  _SurahInfo(38, 'Sad', 88),
  _SurahInfo(39, 'Az-Zumar', 75),
  _SurahInfo(40, 'Ghafir', 85),
  _SurahInfo(41, 'Fussilat', 54),
  _SurahInfo(42, 'Ash-Shura', 53),
  _SurahInfo(43, 'Az-Zukhruf', 89),
  _SurahInfo(44, 'Ad-Dukhan', 59),
  _SurahInfo(45, 'Al-Jathiyah', 37),
  _SurahInfo(46, 'Al-Ahqaf', 35),
  _SurahInfo(47, 'Muhammad', 38),
  _SurahInfo(48, 'Al-Fath', 29),
  _SurahInfo(49, 'Al-Hujurat', 18),
  _SurahInfo(50, 'Qaf', 45),
  _SurahInfo(51, 'Adh-Dhariyat', 60),
  _SurahInfo(52, 'At-Tur', 49),
  _SurahInfo(53, 'An-Najm', 62),
  _SurahInfo(54, 'Al-Qamar', 55),
  _SurahInfo(55, 'Ar-Rahman', 78),
  _SurahInfo(56, 'Al-Waqiah', 96),
  _SurahInfo(57, 'Al-Hadid', 29),
  _SurahInfo(58, 'Al-Mujadilah', 22),
  _SurahInfo(59, 'Al-Hashr', 24),
  _SurahInfo(60, 'Al-Mumtahanah', 13),
  _SurahInfo(61, 'As-Saff', 14),
  _SurahInfo(62, 'Al-Jumuah', 11),
  _SurahInfo(63, 'Al-Munafiqun', 11),
  _SurahInfo(64, 'At-Taghabun', 18),
  _SurahInfo(65, 'At-Talaq', 12),
  _SurahInfo(66, 'At-Tahrim', 12),
  _SurahInfo(67, 'Al-Mulk', 30),
  _SurahInfo(68, 'Al-Qalam', 52),
  _SurahInfo(69, 'Al-Haqqah', 52),
  _SurahInfo(70, 'Al-Maarij', 44),
  _SurahInfo(71, 'Nuh', 28),
  _SurahInfo(72, 'Al-Jinn', 28),
  _SurahInfo(73, 'Al-Muzzammil', 20),
  _SurahInfo(74, 'Al-Muddaththir', 56),
  _SurahInfo(75, 'Al-Qiyamah', 40),
  _SurahInfo(76, 'Al-Insan', 31),
  _SurahInfo(77, 'Al-Mursalat', 50),
  _SurahInfo(78, 'An-Naba', 40),
  _SurahInfo(79, 'An-Naziat', 46),
  _SurahInfo(80, 'Abasa', 42),
  _SurahInfo(81, 'At-Takwir', 29),
  _SurahInfo(82, 'Al-Infitar', 19),
  _SurahInfo(83, 'Al-Mutaffifin', 36),
  _SurahInfo(84, 'Al-Inshiqaq', 25),
  _SurahInfo(85, 'Al-Buruj', 22),
  _SurahInfo(86, 'At-Tariq', 17),
  _SurahInfo(87, 'Al-Ala', 19),
  _SurahInfo(88, 'Al-Ghashiyah', 26),
  _SurahInfo(89, 'Al-Fajr', 30),
  _SurahInfo(90, 'Al-Balad', 20),
  _SurahInfo(91, 'Ash-Shams', 15),
  _SurahInfo(92, 'Al-Layl', 21),
  _SurahInfo(93, 'Ad-Duha', 11),
  _SurahInfo(94, 'Ash-Sharh', 8),
  _SurahInfo(95, 'At-Tin', 8),
  _SurahInfo(96, 'Al-Alaq', 19),
  _SurahInfo(97, 'Al-Qadr', 5),
  _SurahInfo(98, 'Al-Bayyinah', 8),
  _SurahInfo(99, 'Az-Zalzalah', 8),
  _SurahInfo(100, 'Al-Adiyat', 11),
  _SurahInfo(101, 'Al-Qariah', 11),
  _SurahInfo(102, 'At-Takathur', 8),
  _SurahInfo(103, 'Al-Asr', 3),
  _SurahInfo(104, 'Al-Humazah', 9),
  _SurahInfo(105, 'Al-Fil', 5),
  _SurahInfo(106, 'Quraysh', 4),
  _SurahInfo(107, 'Al-Maun', 7),
  _SurahInfo(108, 'Al-Kawthar', 3),
  _SurahInfo(109, 'Al-Kafirun', 6),
  _SurahInfo(110, 'An-Nasr', 3),
  _SurahInfo(111, 'Al-Masad', 5),
  _SurahInfo(112, 'Al-Ikhlas', 4),
  _SurahInfo(113, 'Al-Falaq', 5),
  _SurahInfo(114, 'An-Nas', 6),
];

_SurahInfo _surahInfo(int number) {
  if (number < 1 || number > _allSurahs.length) {
    throw RangeError.range(number, 1, 114, 'number');
  }
  return _allSurahs[number - 1];
}

String getBengaliSurahName(int number) => _surahInfo(number).displayNameBn;
String getEnglishSurahName(int number) => _surahInfo(number).displayName;
String getSurahRevelationLabel(int number) => _surahInfo(number).revelationBn;

const _quranLocationKey = 'noor_quran_last_location';
const _quranReadSurahsKey = 'noor_quran_read_surahs';
final _lastQuranLocation = ValueNotifier<(int, int)?>(null);

Future<void> _restoreQuranLocation() async {
  try {
    final initial = _lastQuranLocation.value;
    final prefs = await SharedPreferences.getInstance();
    if (_lastQuranLocation.value != initial) return;
    final parts = (prefs.getString(_quranLocationKey) ?? '').split(':');
    if (parts.length != 2) {
      _lastQuranLocation.value = null;
      return;
    }
    final chapter = int.tryParse(parts.first);
    final ayah = int.tryParse(parts.last);
    if (chapter == null ||
        chapter < 1 ||
        chapter > 114 ||
        ayah == null ||
        ayah < 1 ||
        ayah > _surahInfo(chapter).ayahCount)
      return;
    _lastQuranLocation.value = (chapter, ayah);
  } catch (_) {
    // The reader is still usable when preferences are unavailable.
  }
}

Future<void> _saveQuranLocation(int chapter, int ayah) async {
  if (chapter < 1 ||
      chapter > 114 ||
      ayah < 1 ||
      ayah > _surahInfo(chapter).ayahCount)
    return;
  final location = (chapter, ayah);
  _lastQuranLocation.value = location;
  try {
    final prefs = await SharedPreferences.getInstance();
    if (_lastQuranLocation.value == location) {
      await prefs.setString(_quranLocationKey, '$chapter:$ayah');
    }
  } catch (_) {
    // Keep the in-memory position even when the disk write fails.
  }
}

int _readAyahCount(Map<int, Set<int>> read, int chapter) =>
    read[chapter]
        ?.where((ayah) => ayah <= _surahInfo(chapter).ayahCount)
        .length ??
    0;

class _ShortSurahsScreenState extends State<ShortSurahsScreen> {
  Set<int> _readSurahs = const {};

  Future<void> _loadReadSurahs() async {
    try {
      final read = await QuranActivityTracker.instance.readAyahsBySurah();
      if (!mounted) return;
      // Ignore legacy chapter flags that may have been set after a partial read.
      setState(
        () =>
            _readSurahs = {
              for (final surah in _allSurahs)
                if (_readAyahCount(read, surah.number) == surah.ayahCount)
                  surah.number,
            },
      );
    } catch (_) {
      // Read markers are optional, not a prerequisite for browsing Quran.
    }
  }

  void _refreshReadSurahs() => unawaited(_loadReadSurahs());

  void _returnToCatalog(int? markedSurah) {
    if (!mounted) return;
    _refreshReadSurahs();
    if (markedSurah == null) return;
    setState(() {
      _selectedTab = _QuranBrowseTab.surah;
      _query.clear();
    });
  }

  @override
  void initState() {
    super.initState();
    _refreshDownloadedAudio();
    unawaited(_restoreQuranLocation());
    _refreshReadSurahs();
    QuranActivityTracker.instance.progressRevision.addListener(
      _refreshReadSurahs,
    );
  }

  Future<void> _refreshDownloadedAudio() async {
    final results = await Future.wait(
      _allSurahs.map(
        (surah) =>
            SurahAudioDownloadService.instance.isDownloaded(surah.number),
      ),
    );
    if (!mounted) return;
    setState(() {
      _downloadedAudioSurahs
        ..clear()
        ..addAll([
          for (var index = 0; index < results.length; index++)
            if (results[index]) _allSurahs[index].number,
        ]);
    });
  }

  void _toggleSingleDownloadPause() {
    final service = SurahAudioDownloadService.instance;
    if (_singleDownloadPaused) {
      service.resumeDownload();
      setState(() => _singleDownloadPaused = false);
    } else {
      service.pauseDownload();
      setState(() => _singleDownloadPaused = true);
    }
  }

  Future<void> _downloadSingleSurah(_SurahInfo info) async {
    if (_downloadingSingleSurah != null ||
        _downloadedAudioSurahs.contains(info.number))
      return;
    setState(() {
      _downloadingSingleSurah = info.number;
      _singleDownloadProgress = 0;
      _singleDownloadPaused = false;
    });
    try {
      await SurahAudioDownloadService.instance.download(
        info.number,
        onProgress: (received, total) {
          if (!mounted || _downloadingSingleSurah != info.number) return;
          setState(() {
            _singleDownloadProgress =
                total == null || total <= 0
                    ? 0
                    : (received / total).clamp(0.0, 1.0).toDouble();
          });
        },
      );
      if (!mounted) return;
      setState(() => _downloadedAudioSurahs.add(info.number));
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${info.number}. ${info.displayName} অডিও অফলাইনে সংরক্ষণ হয়েছে।',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'অডিও ডাউনলোড করা যায়নি। ইন্টারনেট সংযোগ পরীক্ষা করে আবার চেষ্টা করুন।',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _downloadingSingleSurah = null;
          _singleDownloadPaused = false;
          _singleDownloadProgress = 0;
        });
      }
    }
  }

  _QuranBrowseTab _selectedTab = _QuranBrowseTab.surah;
  bool _downloadingAll = false;
  int _downloadedSurahs = 0;
  int? _downloadingSingleSurah;
  double _singleDownloadProgress = 0;
  bool _singleDownloadPaused = false;
  final Set<int> _downloadedAudioSurahs = <int>{};

  Future<void> _downloadAllSurahs() async {
    if (_downloadingAll) return;
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    setState(() {
      _downloadingAll = true;
      _downloadedSurahs = 0;
    });
    try {
      await downloadAllSurahsForOffline(
        includeEnglish: !bn,
        onProgress: (completed, total) {
          if (mounted) setState(() => _downloadedSurahs = completed);
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            bn
                ? '১১৪টি সূরার আরবি পাঠ ও বাংলা অর্থ অফলাইনে পড়া যাবে। অডিও আলাদা করে নামাতে হবে।'
                : 'Arabic text and English translations for all 114 surahs are ready for offline reading. Audio is a separate download.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            bn
                ? 'ডাউনলোড অসম্পূর্ণ। বাকি সূরাগুলোর জন্য ইন্টারনেট সংযোগ দিয়ে আবার চেষ্টা করুন।'
                : 'Download incomplete. Reconnect and retry to save the remaining surahs.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _downloadingAll = false);
    }
  }

  Future<void> _openDivision(int number, {required bool isJuz}) async {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    try {
      final locations = await loadQuranDivisionLocations(
        isJuz: isJuz,
        number: number,
      );
      final surahNumbers = locations.map((item) => item.$1).toSet();
      final surahCache = <int, ShortSurah>{};
      for (final surahNumber in surahNumbers) {
        var sourceSurah = await loadSurahByNumber(surahNumber);
        if (isEnglish) sourceSurah = await withEnglishIfAvailable(sourceSurah);
        surahCache[surahNumber] = sourceSurah;
      }

      final combinedVerses = <ShortSurahVerse>[];
      for (final location in locations) {
        final source = surahCache[location.$1]!;
        final verse = source.verses[location.$2 - 1];
        combinedVerses.add(
          ShortSurahVerse(
            number: verse.number,
            arabic: verse.arabic,
            translation: verse.translation,
            translationNotes: verse.translationNotes,
            translationEn: verse.translationEn,
            translationNotesEn: verse.translationNotesEn,
            sourceSurahNumber: source.number,
            sourceSurahNameBn: getBengaliSurahName(source.number),
            sourceSurahNameAr: source.nameAr,
          ),
        );
      }

      final title =
          isEnglish
              ? '${isJuz ? 'Juz' : 'Page'} $number'
              : '${isJuz ? 'পারা' : 'পৃষ্ঠা'} ${toBengaliDigits(number.toString())}';
      final reader = ShortSurah(
        number: 1,
        nameBn: title,
        nameAr: '',
        ayahCount: combinedVerses.length,
        verses: combinedVerses,
      );
      if (!mounted) return;
      final markedSurah = await Navigator.of(context).push<int>(
        MaterialPageRoute<int>(
          builder:
              (_) => ShortSurahDetailScreen(
                surah: reader,
                openedFromCatalog: true,
              ),
        ),
      );
      _returnToCatalog(markedSurah);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEnglish
                ? 'If the surah text has not been saved, reconnect and download it for offline reading.'
                : 'সূরার পাঠ সংরক্ষিত না থাকলে ইন্টারনেটে সংযোগ দিয়ে অফলাইনে পড়ার জন্য নামিয়ে নিন।',
          ),
        ),
      );
    }
  }

  Future<void> _openSurah(_SurahInfo info, {int ayah = 1}) async {
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    try {
      var available = await loadSurahByNumber(info.number);
      if (isEnglish) available = await withEnglishIfAvailable(available);
      if (!mounted) return;
      final markedSurah = await Navigator.of(context).push<int>(
        MaterialPageRoute<int>(
          builder:
              (_) => ShortSurahDetailScreen(
                surah: available,
                initialAyah: ayah,
                openedFromCatalog: true,
              ),
        ),
      );
      _returnToCatalog(markedSurah);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('সূরার তথ্য লোড করা যায়নি। আবার চেষ্টা করুন।'),
        ),
      );
    }
  }

  final _query = TextEditingController();

  @override
  void dispose() {
    QuranActivityTracker.instance.progressRevision.removeListener(
      _refreshReadSurahs,
    );
    _query.dispose();
    super.dispose();
  }

  String _number(int n, bool bn) =>
      bn ? toBengaliDigits(n.toString()) : n.toString();

  bool _matches(_SurahInfo info, String query) =>
      '${info.name} ${info.displayNameBn} ${info.number} ${_number(info.number, true)}'
          .toLowerCase()
          .contains(query);

  @override
  Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    final query = _query.text.trim().toLowerCase();
    final isSurah = _selectedTab == _QuranBrowseTab.surah;
    final count = _selectedTab == _QuranBrowseTab.juz ? 30 : 604;
    final surahs =
        isSurah
            ? _allSurahs.where((info) => _matches(info, query)).toList()
            : const <_SurahInfo>[];
    final divisions =
        isSurah
            ? const <int>[]
            : [
              for (var i = 1; i <= count; i++)
                if ('$i ${_number(i, true)}'.contains(query)) i,
            ];
    final empty = isSurah ? surahs.isEmpty : divisions.isEmpty;
    final screen = Scaffold(
      backgroundColor: const Color(0xFF05291E),
      appBar: noorAppBar(
        title: bn ? 'আল-কুরআন' : 'Al Quran',
        actions: [
          IconButton(
            key: const Key('quran_download_all'),
            tooltip:
                bn
                    ? '১১৪ সূরা অফলাইনে পড়ার জন্য নামান'
                    : 'Download all 114 surahs for offline reading',
            onPressed: _downloadingAll ? null : _downloadAllSurahs,
            icon: const Icon(Icons.download_for_offline_outlined),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          key: const Key('quran_browse_scroll'),
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  children: [
                    TextField(
                      key: const Key('quran_browse_search'),
                      controller: _query,
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(color: noorIvory),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: switch (_selectedTab) {
                          _QuranBrowseTab.surah =>
                            bn ? 'সূরা খুঁজুন' : 'Search surah',
                          _QuranBrowseTab.juz =>
                            bn ? 'পারা নম্বর' : 'Juz number',
                          _QuranBrowseTab.page =>
                            bn ? 'পৃষ্ঠা নম্বর' : 'Page number',
                        },
                        hintStyle: const TextStyle(color: Color(0xFFD5E8DD)),
                        prefixIcon: const Icon(Icons.search, color: noorGold),
                        suffixIcon:
                            query.isEmpty
                                ? null
                                : IconButton(
                                  tooltip: bn ? 'খোঁজ মুছুন' : 'Clear search',
                                  color: noorGold,
                                  onPressed: () => setState(_query.clear),
                                  icon: const Icon(Icons.close),
                                ),
                        filled: true,
                        fillColor: const Color(0xFF0B3D2B),
                        enabledBorder: _searchBorder(noorGold),
                        focusedBorder: _searchBorder(noorIvory),
                      ),
                    ),
                    const SizedBox(height: 10),
                    DecoratedBox(
                      decoration: noorPanel(radius: 18),
                      child: Row(
                        children: [
                          _buildTab(
                            bn ? 'সূরা' : 'Surah',
                            _QuranBrowseTab.surah,
                          ),
                          _buildTab(bn ? 'পারা' : 'Juz', _QuranBrowseTab.juz),
                          _buildTab(
                            bn ? 'পৃষ্ঠা' : 'Page',
                            _QuranBrowseTab.page,
                          ),
                        ],
                      ),
                    ),
                    if (_downloadingAll) ...[
                      const SizedBox(height: 8),
                      LinearProgressIndicator(
                        value: _downloadedSurahs / 114,
                        color: noorGold,
                      ),
                      Text(
                        '${_number(_downloadedSurahs, bn)} / ${_number(114, bn)}',
                        style: const TextStyle(color: noorIvory),
                      ),
                    ],
                    if (isSurah && query.isEmpty) ...[
                      const SizedBox(height: 12),
                      ValueListenableBuilder<(int, int)?>(
                        valueListenable: _lastQuranLocation,
                        builder:
                            (context, location, child) =>
                                _resumeCard(location, bn),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (empty)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Text(
                      bn ? 'কোনো ফল পাওয়া যায়নি।' : 'No results found.',
                      style: const TextStyle(color: noorIvory),
                    ),
                  ),
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 22),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent:
                        (isSurah ? 92.0 : 65.0) +
                        48.0 *
                            math.max(
                              0.0,
                              MediaQuery.textScalerOf(context).scale(1) - 1,
                            ),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) =>
                        isSurah
                            ? _surahCard(surahs[index], bn)
                            : _divisionCard(divisions[index], bn),
                    childCount: isSurah ? surahs.length : divisions.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );

    final intercept =
        widget.backActive &&
        (_query.text.isNotEmpty || !isSurah || widget.onRootBack != null);
    return PopScope<Object?>(
      canPop: !intercept,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || !intercept) return;
        if (_query.text.isNotEmpty) {
          FocusManager.instance.primaryFocus?.unfocus();
          setState(_query.clear);
        } else if (_selectedTab != _QuranBrowseTab.surah) {
          setState(() => _selectedTab = _QuranBrowseTab.surah);
        } else {
          widget.onRootBack?.call();
        }
      },
      child: screen,
    );
  }

  OutlineInputBorder _searchBorder(Color color) => OutlineInputBorder(
    borderSide: BorderSide(color: color),
    borderRadius: BorderRadius.circular(28),
  );

  Widget _buildTab(String label, _QuranBrowseTab tab) {
    final selected = _selectedTab == tab;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          key: ValueKey('quran_tab_${tab.name}'),
          borderRadius: BorderRadius.circular(18),
          onTap:
              () => setState(() {
                _selectedTab = tab;
                _query.clear();
                FocusScope.of(context).unfocus();
              }),
          child: Container(
            decoration:
                selected
                    ? BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: noorGold, width: 1.5),
                      gradient: const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0xFF49762F),
                          Color(0xFF0A4326),
                          Color(0xFF416213),
                        ],
                      ),
                    )
                    : null,
            padding: const EdgeInsets.symmetric(vertical: 10),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                color: selected ? noorGold : noorIvory,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _resumeCard((int, int)? location, bool bn) {
    final info = _surahInfo(location?.$1 ?? 1);
    return Material(
      color: noorEmerald,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: noorGold),
      ),
      child: InkWell(
        key: const Key('quran_resume_reading'),
        onTap: () => _openSurah(info, ayah: location?.$2 ?? 1),
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF13513C), Color(0xFF052D20)],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 13, 10, 13),
            child: Row(
              children: [
                const ExcludeSemantics(
                  child: CustomPaint(
                    size: Size(102, 58),
                    painter: _QuranResumeArt(),
                  ),
                ),
                const SizedBox(
                  height: 43,
                  width: 12,
                  child: VerticalDivider(
                    width: 12,
                    color: Color(0xFFB39548),
                    thickness: 1,
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        location == null
                            ? (bn ? 'পড়া শুরু করুন' : 'Start reading')
                            : (bn ? 'পড়া চালিয়ে যান' : 'Continue reading'),
                        style: const TextStyle(
                          color: noorGold,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${bn ? info.nameBn : info.name} · ${bn ? 'আয়াত' : 'Ayah'} ${_number(location?.$2 ?? 1, bn)}',
                        key: const Key('quran_resume_location'),
                        style: const TextStyle(color: noorIvory),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.arrow_circle_right_outlined, color: noorGold),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tile({
    required Key key,
    required VoidCallback onTap,
    required Widget child,
  }) => Material(
    color: Colors.transparent,
    child: Ink(
      decoration: noorPanel(radius: 14, selected: true),
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: child,
        ),
      ),
    ),
  );

  Widget _divisionCard(int n, bool bn) {
    final juz = _selectedTab == _QuranBrowseTab.juz;
    return _tile(
      key: ValueKey('quran_division_${_selectedTab.name}_$n'),
      onTap: () => _openDivision(n, isJuz: juz),
      child: Row(
        children: [
          const Icon(Icons.menu_book_outlined, color: noorGold, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              '${juz ? (bn ? 'পারা' : 'Juz') : (bn ? 'পৃষ্ঠা' : 'Page')} ${_number(n, bn)}',
              style: const TextStyle(
                color: noorIvory,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _surahCard(_SurahInfo info, bool bn) {
    final downloading = _downloadingSingleSurah == info.number;
    final downloaded = _downloadedAudioSurahs.contains(info.number);
    return _tile(
      key: ValueKey('quran_surah_${info.number}'),
      onTap: () => _openSurah(info),
      child: Row(
        children: [
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.menu_book_outlined,
                      color: noorGold,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _number(info.number, bn),
                      style: const TextStyle(
                        color: noorGold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (_readSurahs.contains(info.number)) ...[
                      const SizedBox(width: 5),
                      Tooltip(
                        key: ValueKey('quran_surah_read_${info.number}'),
                        message: bn ? 'পড়া হয়েছে' : 'Marked as read',
                        child: const Icon(
                          Icons.check_circle_outline,
                          color: noorGold,
                          size: 14,
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  bn ? info.displayNameBn : info.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: noorIvory,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                Text(
                  bn
                      ? '${info.revelationBn} · ${_number(info.ayahCount, bn)} আয়াত'
                      : '${info.revelationEn} · ${info.ayahCount} ayahs',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFD5E8DD),
                    fontSize: 10,
                  ),
                ),
                if (downloading)
                  LinearProgressIndicator(
                    key: const Key('surah_audio_download_progress'),
                    value: _singleDownloadProgress,
                    color: noorGold,
                    minHeight: 2,
                  ),
              ],
            ),
          ),
          SizedBox(
            width: 38,
            child: IconButton(
              key:
                  downloading
                      ? const Key('surah_audio_download_pause_resume')
                      : Key('surah_audio_download_${info.number}'),
              tooltip:
                  downloading
                      ? (_singleDownloadPaused
                          ? (bn ? 'আবার চালু করুন' : 'Resume download')
                          : (bn ? 'বিরতি' : 'Pause download'))
                      : downloaded
                      ? (bn ? 'অফলাইনে সংরক্ষিত' : 'Saved offline')
                      : (bn ? 'সূরার অডিও নামান' : 'Download full-surah audio'),
              onPressed:
                  downloading
                      ? _toggleSingleDownloadPause
                      : downloaded || _downloadingSingleSurah != null
                      ? null
                      : () => _downloadSingleSurah(info),
              iconSize: 19,
              padding: EdgeInsets.zero,
              icon: Icon(
                downloading
                    ? (_singleDownloadPaused
                        ? Icons.play_arrow_rounded
                        : Icons.pause_rounded)
                    : downloaded
                    ? Icons.download_done_rounded
                    : Icons.download_rounded,
                color: noorGold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ShortSurahDetailScreen extends StatefulWidget {
  const ShortSurahDetailScreen({
    super.key,
    required this.surah,
    this.initialAyah = 1,
    this.initialAyahEnglishSummary,
    this.openedFromCatalog = false,
    this.createAudioPlayer,
  });

  final ShortSurah surah;
  final int initialAyah;
  // The Home card's bundled meaning is only a fallback for that exact verse.
  final String? initialAyahEnglishSummary;
  final bool openedFromCatalog;
  final AudioPlayer Function()? createAudioPlayer;

  @override
  State<ShortSurahDetailScreen> createState() => _ShortSurahDetailScreenState();
}

class _ShortSurahDetailScreenState extends State<ShortSurahDetailScreen>
    with WidgetsBindingObserver {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _markingRead = false;
  Map<int, Set<int>> _readAyahs = const {};
  bool _isBookmarked = false;
  bool _bookmarkLoading = false;
  bool _audioLoading = false;
  bool _audioDownloading = false;
  bool _hasOfflineSurahAudio = false;
  bool _offlineAudioActive = false;
  static const _autoplayPref = 'quran_reader_autoplay';
  bool _autoPlayNextAyah = false;
  bool _autoplayChanged = false;
  int? _playingAyahIndex;
  int? _pageTarget;
  Future<void> _audioQueue = Future<void>.value();
  bool _streakDialogVisible = false;
  double _readerScale = 1;
  double? _pinchStartDistance;
  double _pinchStartScale = 1;
  final _readerTouches = <int, Offset>{};

  bool get _isPinching => _readerTouches.length >= 2;
  int _audioOperationId = 0;
  late final AudioPlayer _audioPlayer;
  PlayerState _playerState = PlayerState.stopped;
  late final StreamSubscription<PlayerState> _playerStateSubscription;
  late final StreamSubscription<void> _audioCompletionSubscription;

  ShortSurahVerse get _currentVerse => widget.surah.verses[_currentIndex];
  int get _currentSurahNumber =>
      _currentVerse.sourceSurahNumber ?? widget.surah.number;
  String get _currentSurahNameBn => getBengaliSurahName(_currentSurahNumber);
  String get _bookmarkId => '$_currentSurahNumber:${_currentVerse.number}';
  String get _audioUrl =>
      buildAyahAudioUrl(_currentSurahNumber, _currentVerse.number);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentIndex =
        (widget.initialAyah - 1)
            .clamp(0, widget.surah.verses.length - 1)
            .toInt();
    _pageController = PageController(initialPage: _currentIndex);
    _audioPlayer = widget.createAudioPlayer?.call() ?? AudioPlayer();
    unawaited(_loadAutoplay());
    _loadBookmark();
    _loadOfflineSurahAudio();
    // The underlying catalog may still be mounted while this route builds.
    // Publish its resume card update only after both routes finish this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_recordAyahAndCheckMilestone(_currentVerse));
    });
    QuranActivityTracker.instance.startReading();
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((
      state,
    ) {
      if (mounted) setState(() => _playerState = state);
    });
    _audioCompletionSubscription = _audioPlayer.onPlayerComplete.listen(
      (_) => _onAudioComplete(),
    );
  }

  Future<void> _loadAutoplay() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted && !_autoplayChanged) {
      setState(() => _autoPlayNextAyah = prefs.getBool(_autoplayPref) ?? false);
    }
  }

  Future<void> _setAutoplay(bool value) async {
    setState(() {
      _autoplayChanged = true;
      _autoPlayNextAyah = value;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_autoplayPref, value);
  }

  void _onAudioComplete() {
    if (!mounted || _offlineAudioActive || _playingAyahIndex != _currentIndex)
      return;
    _playingAyahIndex = null;
    final next = _currentIndex + 1;
    if (!_autoPlayNextAyah ||
        _pageTarget != null ||
        _markingRead ||
        ModalRoute.of(context)?.isCurrent != true ||
        next >= widget.surah.verses.length)
      return;
    final nextChapter =
        widget.surah.verses[next].sourceSurahNumber ?? widget.surah.number;
    if (nextChapter == _currentSurahNumber) _goToVerse(next);
  }

  // Queue media calls because page swipes can arrive while a URL is preparing.
  // Superseded operations must not start audio for the wrong ayah.
  Future<void> _withAudio(Future<void> Function(int) run) {
    final operationId = ++_audioOperationId;
    setState(() => _audioLoading = true);
    final work = _audioQueue.then((_) async {
      if (!mounted || operationId != _audioOperationId) return;
      try {
        await run(operationId);
      } catch (_) {
        if (!mounted || operationId != _audioOperationId) return;
        final localAudio = _offlineAudioActive;
        _offlineAudioActive = false;
        _playingAyahIndex = null;
        final english = Localizations.localeOf(context).languageCode == 'en';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              localAudio
                  ? (english
                      ? 'Could not play the saved audio.'
                      : 'সংরক্ষিত অডিও চালানো যায়নি।')
                  : (english
                      ? 'Ayah audio streams online. Reconnect, or play previously downloaded surah audio.'
                      : 'আয়াতের অডিও ইন্টারনেট থেকে চলে। সংযোগ দিন অথবা আগে নামানো সূরার অডিও চালান।'),
            ),
          ),
        );
      } finally {
        if (mounted && operationId == _audioOperationId) {
          setState(() => _audioLoading = false);
        }
      }
    });
    _audioQueue = work;
    return work;
  }

  bool _isCurrentAudio(int operationId, int index) =>
      mounted && operationId == _audioOperationId && _currentIndex == index;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      QuranActivityTracker.instance.startReading();
    } else {
      QuranActivityTracker.instance.stopReading();
    }
  }

  Future<void> _recordAyahAndCheckMilestone(ShortSurahVerse verse) async {
    unawaited(
      _saveQuranLocation(
        verse.sourceSurahNumber ?? widget.surah.number,
        verse.number,
      ),
    );
    final tracker = QuranActivityTracker.instance;
    QuranStreakNotice? notice;
    try {
      await tracker.recordAyah(
        verse.sourceSurahNumber ?? widget.surah.number,
        verse.number,
      );
      final progress = await tracker.readAyahsBySurah();
      if (!mounted) return;
      setState(() => _readAyahs = progress);
      if (_streakDialogVisible || ModalRoute.of(context)?.isCurrent == false)
        return;
      notice = await tracker.consumeTodayStreakNotice();
    } catch (_) {
      // A storage error must not interrupt reading.
      return;
    }
    if (!mounted || notice == null || _streakDialogVisible) return;
    final celebration = notice;
    final bengali = Localizations.localeOf(context).languageCode == 'bn';
    _streakDialogVisible = true;
    try {
      await showDialog<void>(
        context: context,
        builder:
            (_) => QuranStreakDialog(
              streak: celebration.streak,
              isMilestone: celebration.isMilestone,
              bengali: bengali,
            ),
      );
    } finally {
      _streakDialogVisible = false;
    }
  }

  Future<void> _loadOfflineSurahAudio() async {
    // Division readers can span multiple surahs and do not have one chapter MP3.
    if (widget.surah.verses.any((verse) => verse.sourceSurahNumber != null)) {
      return;
    }
    final available = await SurahAudioDownloadService.instance.isDownloaded(
      widget.surah.number,
    );
    if (mounted) setState(() => _hasOfflineSurahAudio = available);
  }

  Future<void> _downloadCurrentSurahAudio() async {
    if (_audioDownloading || _hasOfflineSurahAudio) return;
    if (widget.surah.verses.any((verse) => verse.sourceSurahNumber != null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'A single-surah audio download is not available for Juz or page reading. Download the surah from the Surah list.',
          ),
        ),
      );
      return;
    }
    setState(() => _audioDownloading = true);
    try {
      await SurahAudioDownloadService.instance.download(widget.surah.number);
      if (!mounted) return;
      setState(() => _hasOfflineSurahAudio = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Full-surah audio has been saved for offline listening.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Audio download failed. Check your internet connection and try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _audioDownloading = false);
    }
  }

  Future<void> _playOfflineSurahAudio() async {
    if (!_hasOfflineSurahAudio || _audioLoading) return;
    final chapterNumber = widget.surah.number;
    final index = _currentIndex;
    await _withAudio((operationId) async {
      _playingAyahIndex = null;
      if (_offlineAudioActive && _audioPlayer.state == PlayerState.playing) {
        await _audioPlayer.pause();
      } else if (_offlineAudioActive &&
          _audioPlayer.state == PlayerState.paused) {
        await _audioPlayer.resume();
      } else {
        final file = await SurahAudioDownloadService.instance.fileForSurah(
          chapterNumber,
        );
        if (!_isCurrentAudio(operationId, index)) return;
        await _audioPlayer.stop();
        if (!_isCurrentAudio(operationId, index)) return;
        _offlineAudioActive = true;
        await _audioPlayer.play(DeviceFileSource(file.path));
      }
    });
  }

  Future<void> _loadBookmark() async {
    final itemId = _bookmarkId;
    try {
      final saved = await AppDatabase.instance.isBookmarked(
        'quran_ayah',
        itemId,
      );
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
        SnackBar(
          content: Text(
            next ? 'আয়াতটি বুকমার্কে সংরক্ষিত হয়েছে।' : 'Bookmark removed.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not save the bookmark. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _bookmarkLoading = false);
    }
  }

  void _skipPreviousAyah() {
    if (_currentIndex > 0) _goToVerse(_currentIndex - 1);
  }

  void _skipNextAyah() {
    if (_currentIndex < widget.surah.verses.length - 1)
      _goToVerse(_currentIndex + 1);
  }

  void _setReaderScale(double scale) {
    final next = scale.clamp(.8, 2.0).toDouble();
    if ((next - _readerScale).abs() >= .005) {
      setState(() => _readerScale = next);
    }
  }

  double _touchDistance() {
    final points = _readerTouches.values.take(2).toList(growable: false);
    return (points[0] - points[1]).distance;
  }

  void _readerPointerDown(PointerDownEvent event) {
    if (event.kind != PointerDeviceKind.touch) return;
    _readerTouches[event.pointer] = event.position;
    if (_readerTouches.length == 2) {
      _pinchStartDistance = math.max(1, _touchDistance());
      _pinchStartScale = _readerScale;
      setState(() {});
    }
  }

  void _readerPointerMove(PointerMoveEvent event) {
    if (!_readerTouches.containsKey(event.pointer)) return;
    _readerTouches[event.pointer] = event.position;
    if (_isPinching && _pinchStartDistance != null) {
      _setReaderScale(
        _pinchStartScale * _touchDistance() / _pinchStartDistance!,
      );
    }
  }

  void _readerPointerEnd(PointerEvent event) {
    final wasPinching = _isPinching;
    if (_readerTouches.remove(event.pointer) == null || !wasPinching) return;
    if (_isPinching) {
      _pinchStartDistance = math.max(1, _touchDistance());
      _pinchStartScale = _readerScale;
    } else {
      _pinchStartDistance = null;
      setState(() {});
    }
  }

  Future<void> _markAsRead() async {
    if (_markingRead) return;
    final chapter = _currentSurahNumber;
    final ayah = _currentVerse.number;
    setState(() => _markingRead = true);
    try {
      final tracker = QuranActivityTracker.instance;
      final readAyahs = await tracker.readAyahsBySurah();
      final total = _surahInfo(chapter).ayahCount;
      final completed = _readAyahCount(readAyahs, chapter);
      await _saveQuranLocation(chapter, ayah);
      if (!mounted) return;
      if (completed < total) {
        final bn = Localizations.localeOf(context).languageCode == 'bn';
        final progress =
            bn ? toBengaliDigits('$completed/$total') : '$completed/$total';
        setState(() {
          _markingRead = false;
          _readAyahs = readAyahs;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              bn
                  ? 'অগ্রগতি সেভ হয়েছে: $progress আয়াত। সব আয়াত পড়লে সূরা সম্পন্ন হবে।'
                  : 'Progress saved: $progress ayahs. Read all ayahs to complete this Surah.',
            ),
          ),
        );
        return;
      }
      final prefs = await SharedPreferences.getInstance();
      final read =
          (prefs.getStringList(_quranReadSurahsKey) ?? <String>[]).toSet()
            ..add('$chapter');
      if (!await prefs.setStringList(
        _quranReadSurahsKey,
        read.toList()..sort(),
      )) {
        throw StateError('Could not save read status');
      }
      if (!mounted) return;
      final navigator = Navigator.of(context);
      if (widget.openedFromCatalog && navigator.canPop()) {
        navigator.pop(chapter);
      } else {
        navigator.pushReplacement<void, void>(
          MaterialPageRoute<void>(builder: (_) => const ShortSurahsScreen()),
        );
      }
    } catch (_) {
      if (!mounted) return;
      final english = Localizations.localeOf(context).languageCode == 'en';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            english
                ? 'Could not save. Please try again.'
                : 'সংরক্ষণ হয়নি। আবার চেষ্টা করুন।',
          ),
        ),
      );
      setState(() => _markingRead = false);
    }
  }

  Future<void> _toggleAudio() async {
    if (_audioLoading) return;
    final index = _currentIndex;
    final url = _audioUrl;
    await _withAudio((operationId) async {
      final state = _audioPlayer.state;
      if (state == PlayerState.playing) {
        await _audioPlayer.pause();
        return;
      }
      if (state == PlayerState.paused &&
          (_offlineAudioActive || _playingAyahIndex == index)) {
        await _audioPlayer.resume();
        return;
      }
      await _audioPlayer.stop();
      if (!_isCurrentAudio(operationId, index)) return;
      _offlineAudioActive = false;
      _playingAyahIndex = index;
      await _audioPlayer.play(UrlSource(url));
    });
  }

  void _onVerseChanged(int index) {
    if (_currentIndex == index) return;
    final wasOffline = _offlineAudioActive;
    final needStop =
        _audioLoading ||
        _audioPlayer.state == PlayerState.playing ||
        _audioPlayer.state == PlayerState.paused;
    _playingAyahIndex = null;
    setState(() {
      _currentIndex = index;
      _isBookmarked = false;
    });
    final shouldAutoplay = _autoPlayNextAyah && !wasOffline;
    final url = _audioUrl;
    if (needStop || shouldAutoplay || wasOffline) {
      unawaited(
        _withAudio((operationId) async {
          await _audioPlayer.stop();
          if (!_isCurrentAudio(operationId, index)) return;
          _offlineAudioActive = false;
          if (!shouldAutoplay || !_autoPlayNextAyah) return;
          _playingAyahIndex = index;
          await _audioPlayer.play(UrlSource(url));
        }),
      );
    }
    unawaited(_recordAyahAndCheckMilestone(_currentVerse));
    unawaited(_loadBookmark());
  }

  String? _englishSummaryFor(ShortSurahVerse verse) =>
      verse.translationEn == null && verse.number == widget.initialAyah
          ? widget.initialAyahEnglishSummary
          : null;

  Future<void> _shareAyah() async {
    final verse = _currentVerse;
    final isEnglish = Localizations.localeOf(context).languageCode == 'en';
    final summary = isEnglish ? _englishSummaryFor(verse) : null;
    final englishTranslation = verse.translationEn;
    final useBengali =
        isEnglish &&
        (englishTranslation == null || englishTranslation.trim().isEmpty) &&
        summary == null;
    final text = buildAyahShareText(
      surahName:
          isEnglish
              ? _allSurahs[_currentSurahNumber - 1].displayName
              : 'সূরা $_currentSurahNameBn',
      ayahNumber: verse.number,
      surahNumber: _currentSurahNumber,
      arabic: verse.arabic,
      translation:
          !isEnglish || useBengali
              ? verse.translation
              : summary ?? englishTranslation!,
      isEnglish: isEnglish,
      isEnglishSummary: summary != null,
      useBengaliTranslation: useBengali,
    );
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not share. Please try again.')),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    QuranActivityTracker.instance.stopReading();
    ++_audioOperationId;
    _playerStateSubscription.cancel();
    _audioCompletionSubscription.cancel();
    _pageController.dispose();
    unawaited(_audioQueue.whenComplete(_audioPlayer.dispose));
    super.dispose();
  }

  Future<void> _goToVerse(int index) async {
    if (index == _currentIndex ||
        index < 0 ||
        index >= widget.surah.verses.length ||
        !_pageController.hasClients)
      return;
    _pageTarget = index;
    await _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeInOut,
    );
    if (_pageTarget == index) _pageTarget = null;
  }

  void _showReaderZoom(bool english) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder:
          (context) => StatefulBuilder(
            builder:
                (context, updateSheet) => SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          english ? 'Reading text size' : 'পড়ার লেখার আকার',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        _ReaderZoomControls(
                          scale: _readerScale,
                          english: english,
                          ink: Theme.of(context).colorScheme.onSurface,
                          onChange: (value) {
                            _setReaderScale(value);
                            updateSheet(() {});
                          },
                        ),
                      ],
                    ),
                  ),
                ),
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final english = Localizations.localeOf(context).languageCode == 'en';
    final paper = dark ? const Color(0xFF0D231C) : const Color(0xFFEDE6D8);
    final ink = dark ? const Color(0xFFF0E5CA) : const Color(0xFF282A22);
    final muted = dark ? const Color(0xFFC5C7AA) : const Color(0xFF515944);
    final panel = dark ? const Color(0xFF1D342A) : const Color(0xFFE7DDC8);
    final stroke = dark ? const Color(0xFF3A5143) : const Color(0xFFC5B799);
    final accent = dark ? const Color(0xFFC0CF9D) : const Color(0xFF345947);
    final onAccent = dark ? const Color(0xFF162A20) : const Color(0xFFFFF1D5);
    final total = widget.surah.verses.length;
    final chapterTotal = _surahInfo(_currentSurahNumber).ayahCount;
    final chapterRead = _readAyahCount(_readAyahs, _currentSurahNumber);
    final chapterComplete = chapterRead == chapterTotal;
    final canDownload = widget.surah.verses.every(
      (verse) => verse.sourceSurahNumber == null,
    );

    return Scaffold(
      key: const Key('quran_reader_scaffold'),
      backgroundColor: paper,
      appBar: AppBar(
        toolbarHeight: 50,
        backgroundColor: paper,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        actions: [
          IconButton(
            tooltip:
                _isBookmarked
                    ? (english ? 'Remove bookmark' : 'বুকমার্ক সরান')
                    : (english ? 'Bookmark' : 'বুকমার্ক'),
            onPressed: _bookmarkLoading ? null : _toggleBookmark,
            icon: Icon(_isBookmarked ? Icons.bookmark : Icons.bookmark_border),
          ),
          IconButton(
            tooltip: english ? 'Share ayah' : 'আয়াত শেয়ার করুন',
            onPressed: _shareAyah,
            icon: const Icon(Icons.share_outlined),
          ),
          PopupMenuButton<String>(
            tooltip: english ? 'More reading options' : 'পড়ার আরও অপশন',
            icon: Icon(Icons.more_horiz, color: muted),
            onSelected: (value) {
              switch (value) {
                case 'offline':
                  if (_hasOfflineSurahAudio) {
                    _playOfflineSurahAudio();
                  } else {
                    _downloadCurrentSurahAudio();
                  }
                case 'sources':
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const _SourceAttribution(),
                    ),
                  );
              }
            },
            itemBuilder:
                (context) => [
                  if (canDownload)
                    PopupMenuItem(
                      value: 'offline',
                      enabled: !_audioDownloading && !_audioLoading,
                      child: Text(
                        _audioDownloading
                            ? (english ? 'Downloading…' : 'নামানো হচ্ছে…')
                            : _hasOfflineSurahAudio
                            ? (english
                                ? 'Play saved Surah audio'
                                : 'সংরক্ষিত সূরা শুনুন')
                            : (english
                                ? 'Download Surah audio'
                                : 'সূরার অডিও নামান'),
                      ),
                    ),
                  PopupMenuItem(
                    value: 'sources',
                    child: Text(
                      english ? 'Sources & Copyright' : 'উৎস ও স্বত্ব',
                    ),
                  ),
                ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Listener(
              key: const Key('quran_reader_zoom_region'),
              behavior: HitTestBehavior.opaque,
              onPointerDown: _readerPointerDown,
              onPointerMove: _readerPointerMove,
              onPointerUp: _readerPointerEnd,
              onPointerCancel: _readerPointerEnd,
              child: PageView.builder(
                controller: _pageController,
                physics:
                    _isPinching
                        ? const NeverScrollableScrollPhysics()
                        : const PageScrollPhysics(),
                itemCount: total,
                onPageChanged: _onVerseChanged,
                itemBuilder: (context, index) {
                  final verse = widget.surah.verses[index];
                  final chapter =
                      verse.sourceSurahNumber ?? widget.surah.number;
                  final info = _surahInfo(chapter);
                  final note =
                      english
                          ? (verse.translationNotesEn ?? '')
                          : verse.translationNotes;
                  final summary = english ? _englishSummaryFor(verse) : null;
                  final translation =
                      english
                          ? (verse.translationEn ??
                              summary ??
                              'English translation unavailable. Connect to the internet and reopen this surah.')
                          : verse.translation;
                  final positionText =
                      english
                          ? 'Ayah ${verse.number} / ${info.ayahCount}'
                          : 'আয়াত ${toBengaliDigits('${verse.number} / ${info.ayahCount}')}';
                  return ListView(
                    key: ValueKey(
                      'quran-reader-$chapter-${verse.number}-$index',
                    ),
                    physics:
                        _isPinching
                            ? const NeverScrollableScrollPhysics()
                            : null,
                    padding: const EdgeInsets.only(bottom: 18),
                    children: [
                      CustomPaint(
                        key: ValueKey('quran_reader_hero_$chapter'),
                        painter: _QuietSurahCover(chapter: chapter, dark: dark),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(24, 27, 24, 17),
                          child: Column(
                            children: [
                              Text(
                                english ? info.displayName : info.displayNameBn,
                                key: const Key('quran_reader_title'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 24,
                                  height: 1.18,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 9),
                              Wrap(
                                key: const Key('quran_reader_metadata'),
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 7,
                                runSpacing: 5,
                                children: [
                                  _ReaderStatusPill(
                                    text:
                                        english
                                            ? info.revelationEn
                                            : info.revelationBn,
                                    fill: panel,
                                    ink: muted,
                                    border: stroke,
                                  ),
                                  _ReaderStatusPill(
                                    key: const Key('quran_reader_position'),
                                    text: positionText,
                                    fill: panel,
                                    ink: accent,
                                    border: stroke,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(19, 4, 12, 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: ExcludeSemantics(
                                child: LinearProgressIndicator(
                                  key: const Key('quran_reader_progress'),
                                  value: verse.number / info.ayahCount,
                                  minHeight: 4,
                                  borderRadius: BorderRadius.circular(8),
                                  backgroundColor: stroke,
                                  color: accent,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              key: const Key('quran_reader_zoom_options'),
                              tooltip: english ? 'Text size' : 'লেখার আকার',
                              onPressed: () => _showReaderZoom(english),
                              icon: const Icon(
                                Icons.text_fields_rounded,
                                size: 20,
                              ),
                              color: muted,
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(23, 8, 23, 0),
                        child: Column(
                          children: [
                            Directionality(
                              textDirection: TextDirection.rtl,
                              child: Text(
                                verse.arabic,
                                key: const Key('quran_reader_arabic'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 35 * _readerScale,
                                  height: 1.68,
                                  color: ink,
                                  fontFamily: 'Amiri',
                                ),
                              ),
                            ),
                            const SizedBox(height: 21),
                            Text(
                              translation,
                              key: const Key('quran_reader_translation'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: ink,
                                fontSize: 20 * _readerScale,
                                height: 1.58,
                              ),
                            ),
                            if (summary != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'Concise English meaning',
                                  style: TextStyle(color: muted, fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                      if (note.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(18, 25, 18, 0),
                          child: Material(
                            color: panel,
                            borderRadius: BorderRadius.circular(14),
                            clipBehavior: Clip.antiAlias,
                            child: ExpansionTile(
                              key: ValueKey(
                                'quran_reader_tafsir_$chapter-${verse.number}',
                              ),
                              title: Text(
                                english ? 'Tafsir & notes' : 'তাফসির',
                                style: TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              iconColor: muted,
                              collapsedIconColor: muted,
                              shape: const Border(),
                              collapsedShape: const Border(),
                              childrenPadding: const EdgeInsets.fromLTRB(
                                14,
                                1,
                                14,
                                16,
                              ),
                              expandedCrossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                SelectableText.rich(
                                  TextSpan(
                                    children: buildTranslationNoteSpans(
                                      note,
                                      TextStyle(
                                        color: ink,
                                        fontSize: 16 * _readerScale,
                                        height: 1.7,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
          SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(18, 4, 18, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  key: const Key('quran_reader_audio_dock'),
                  padding: const EdgeInsets.fromLTRB(9, 1, 9, 8),
                  decoration: BoxDecoration(
                    color: panel,
                    border: Border.all(color: stroke),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.headphones_rounded,
                            color: muted,
                            size: 16,
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              english
                                  ? 'Auto-play next ayah'
                                  : 'পরের আয়াত অটো-প্লে',
                              style: TextStyle(
                                color: ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          Semantics(
                            label:
                                english
                                    ? 'Auto-play next ayah'
                                    : 'পরের আয়াত অটো-প্লে',
                            child: Switch(
                              key: const Key('quran_reader_autoplay'),
                              value: _autoPlayNextAyah,
                              onChanged: _setAutoplay,
                              activeThumbColor: accent,
                            ),
                          ),
                        ],
                      ),
                      IntrinsicHeight(
                        child: Row(
                          key: const Key('quran_reader_player_bar'),
                          spacing: 7,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 2,
                              child: _ReaderPlaybackButton(
                                key: const Key('quran_reader_previous'),
                                label: english ? 'Previous ayah' : 'আগের আয়াত',
                                icon: Icons.skip_previous_rounded,
                                border: stroke,
                                foreground: ink,
                                background: paper,
                                onPressed:
                                    _currentIndex == 0 || _markingRead
                                        ? null
                                        : _skipPreviousAyah,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: _ReaderPlaybackButton(
                                primary: true,
                                key: const Key('quran_reader_play'),
                                label:
                                    _audioLoading
                                        ? (english ? 'Loading…' : 'লোড হচ্ছে…')
                                        : _playerState == PlayerState.playing
                                        ? (english ? 'Pause' : 'বিরতি')
                                        : (english ? 'Play' : 'প্লে'),
                                icon:
                                    _playerState == PlayerState.playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                border: stroke,
                                foreground: onAccent,
                                background: accent,
                                loading: _audioLoading,
                                onPressed:
                                    _audioLoading || _markingRead
                                        ? null
                                        : _toggleAudio,
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: _ReaderPlaybackButton(
                                key: const Key('quran_reader_next'),
                                label: english ? 'Next ayah' : 'পরের আয়াত',
                                icon: Icons.skip_next_rounded,
                                border: stroke,
                                foreground: ink,
                                background: paper,
                                onPressed:
                                    _currentIndex == total - 1 || _markingRead
                                        ? null
                                        : _skipNextAyah,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    key: const Key('quran_reader_mark_read'),
                    onPressed: _markingRead ? null : _markAsRead,
                    icon: Icon(
                      chapterComplete
                          ? Icons.check_circle_outline
                          : Icons.bookmark_outline,
                      size: 22,
                    ),
                    label: Text(
                      chapterComplete
                          ? (english ? 'Mark as read' : 'পড়া হয়েছে')
                          : (english ? 'Save progress' : 'অগ্রগতি সেভ'),
                      textAlign: TextAlign.center,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: panel,
                      foregroundColor: ink,
                      side: BorderSide(color: stroke),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      padding: const EdgeInsets.symmetric(
                        vertical: 13,
                        horizontal: 8,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ReaderStatusPill extends StatelessWidget {
  const _ReaderStatusPill({
    super.key,
    required this.text,
    required this.fill,
    required this.ink,
    required this.border,
  });

  final String text;
  final Color fill, ink, border;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: fill,
      borderRadius: BorderRadius.circular(40),
      border: Border.all(color: border),
    ),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(color: ink, fontSize: 11.5, fontWeight: FontWeight.w700),
    ),
  );
}

class _ReaderPlaybackButton extends StatelessWidget {
  const _ReaderPlaybackButton({
    super.key,
    required this.label,
    required this.icon,
    required this.foreground,
    required this.background,
    required this.border,
    required this.onPressed,
    this.loading = false,
    this.primary = false,
  });

  final String label;
  final IconData icon;
  final Color foreground, background, border;
  final VoidCallback? onPressed;
  final bool loading, primary;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: onPressed,
    style: FilledButton.styleFrom(
      minimumSize: const Size(0, 48),
      side: BorderSide(color: primary ? Colors.transparent : border),
      backgroundColor: background,
      disabledBackgroundColor: background.withValues(alpha: .7),
      foregroundColor: foreground,
      disabledForegroundColor: foreground.withValues(alpha: .65),
      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(primary ? 26 : 13),
      ),
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox.square(
            dimension: 17,
            child: CircularProgressIndicator(strokeWidth: 2, color: foreground),
          )
        else
          Icon(icon, size: primary ? 25 : 20),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
        ),
      ],
    ),
  );
}

class _ReaderZoomControls extends StatelessWidget {
  const _ReaderZoomControls({
    required this.scale,
    required this.english,
    required this.ink,
    required this.onChange,
  });

  final double scale;
  final bool english;
  final Color ink;
  final ValueChanged<double> onChange;

  @override
  Widget build(BuildContext context) {
    final percent = '${(scale * 100).round()}%';
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: const Key('quran_reader_zoom_out'),
          color: ink,
          tooltip: english ? 'Smaller text' : 'লেখা ছোট করুন',
          onPressed: scale <= .805 ? null : () => onChange(scale - .1),
          icon: const Icon(Icons.remove, size: 18),
        ),
        TextButton(
          key: const Key('quran_reader_zoom_reset'),
          onPressed: () => onChange(1),
          style: TextButton.styleFrom(
            foregroundColor: ink,
            padding: EdgeInsets.zero,
            minimumSize: const Size(44, 44),
          ),
          child: Text(english ? percent : toBengaliDigits(percent)),
        ),
        IconButton(
          key: const Key('quran_reader_zoom_in'),
          color: ink,
          tooltip: english ? 'Larger text' : 'লেখা বড় করুন',
          onPressed: scale >= 1.995 ? null : () => onChange(scale + .1),
          icon: const Icon(Icons.add, size: 18),
        ),
      ],
    );
  }
}

class _QuietSurahCover extends CustomPainter {
  const _QuietSurahCover({required this.chapter, required this.dark});

  final int chapter;
  final bool dark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final hue = (chapter * 137.508) % 360;
    final wash =
        HSLColor.fromAHSL(
          dark ? .23 : .25,
          hue,
          .25,
          dark ? .33 : .65,
        ).toColor();
    final gold = dark ? const Color(0xFFB59954) : const Color(0xFF8D7244);
    final bounds = Offset.zero & size;
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [wash, wash.withValues(alpha: .005)],
        ).createShader(bounds),
    );
    final shoulder = .19 + (chapter % 7) * .008;
    final arch =
        Path()
          ..moveTo(0, h * .98)
          ..quadraticBezierTo(w * .06, h * .76, w * shoulder, h * .67)
          ..cubicTo(w * .24, h * .17, w * .41, h * .28, w * .50, h * .05)
          ..cubicTo(
            w * .59,
            h * .28,
            w * .76,
            h * .17,
            w * (1 - shoulder),
            h * .67,
          )
          ..quadraticBezierTo(w * .94, h * .76, w, h * .98);
    canvas.drawPath(
      arch,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = LinearGradient(
          colors: [
            gold.withValues(alpha: .16),
            gold,
            gold.withValues(alpha: .16),
          ],
        ).createShader(bounds),
    );
    final motif =
        Paint()
          ..color = gold.withValues(alpha: dark ? .16 : .20)
          ..style = PaintingStyle.stroke
          ..strokeWidth = .7;
    final sides =
        Path()
          ..addRect(Rect.fromLTWH(0, 0, w * .21, h))
          ..addRect(Rect.fromLTWH(w * .79, 0, w * .21, h));
    canvas.save();
    canvas.clipPath(sides);
    final step = 16.0 + chapter % 4;
    final count = 6 + (chapter % 3) * 2;
    for (double y = -2 + (chapter % 5).toDouble(); y < h + 10; y += step) {
      for (double x = -4; x < w + 10; x += step) {
        final rosette = Path();
        for (var i = 0; i < count * 2; i++) {
          final angle = i * math.pi / count;
          final radii = i.isEven ? step * .53 : step * .29;
          final dx = x + math.cos(angle) * radii;
          final dy = y + math.sin(angle) * radii;
          if (i == 0) {
            rosette.moveTo(dx, dy);
          } else {
            rosette.lineTo(dx, dy);
          }
        }
        canvas.drawPath(rosette..close(), motif);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QuietSurahCover old) =>
      old.chapter != chapter || old.dark != dark;
}

class _SourceAttribution extends StatelessWidget {
  const _SourceAttribution();

  Future<void> _openSource(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
      height: 1.6,
    );
    final linkStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.primary,
      decoration: TextDecoration.underline,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Sources & Copyright')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bundled Arabic Quran Text',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tanzil Quran Text (Uthmani, Version 1.1), Tanzil Project. '
                    'অ্যাপের সঙ্গে থাকা আরবি পাঠ অপরিবর্তিত রাখা হয়েছে। '
                    'ইন্টারনেট থেকে নামানো আরবি পাঠ QuranEnc.com থেকে আসে।',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => _openSource('https://tanzil.net'),
                    child: Text('https://tanzil.net', style: linkStyle),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Bengali Translation & Notes',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'ড. আবূ বকর মুহাম্মাদ যাকারিয়া, QuranEnc.com, সংস্করণ 1.1.1। '
                    'অনুবাদ ও টীকা অপরিবর্তিত রাখা হয়েছে।',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap:
                        () => _openSource(
                          'https://quranenc.com/bn/browse/bengali_zakaria',
                        ),
                    child: Text(
                      'https://quranenc.com/bn/browse/bengali_zakaria',
                      style: linkStyle,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'English Translation',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Saheeh International, published by Noor International Center, QuranEnc.com, version 1.1.2. The published translation and footnotes are shown unchanged.',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap:
                        () => _openSource(
                          'https://quranenc.com/en/browse/english_saheeh',
                        ),
                    child: Text(
                      'https://quranenc.com/en/browse/english_saheeh',
                      style: linkStyle,
                    ),
                  ),
                  const SizedBox(height: 18),
                  InkWell(
                    onTap:
                        () => _openSource(
                          'https://tanzil.net/docs/quran_metadata',
                        ),
                    child: Text(
                      'Juz and Madina page index: Tanzil Quran Metadata (CC BY)',
                      style: linkStyle,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Full-surah Audio',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'তিলাওয়াত: Mishary Rashid Alafasy। অডিও উৎস: MP3Quran.net.',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => _openSource('https://www.mp3quran.net/'),
                    child: Text('https://www.mp3quran.net/', style: linkStyle),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Required Tanzil Copyright & License Notice',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  const SelectableText(
                    'Tanzil Quran Text (Uthmani, Version 1.1)\n'
                    'Copyright (C) 2007-2021 Tanzil Project\n'
                    'License: Creative Commons Attribution 3.0\n\n'
                    'This copy of the Quran text is carefully produced, highly '
                    'verified and continuously monitored by a group of specialists '
                    'in Tanzil Project.\n\n'
                    'TERMS OF USE:\n'
                    '- Permission is granted to copy and distribute verbatim copies '
                    'of this text, but CHANGING IT IS NOT ALLOWED.\n'
                    '- This Quran text can be used in any website or application, '
                    'provided that its source (Tanzil Project) is clearly indicated, '
                    'and a link is made to tanzil.net to enable users to keep track '
                    'of changes.\n'
                    '- This copyright notice shall be included in all verbatim '
                    'copies of the text, and shall be reproduced appropriately in '
                    'all files derived from or containing substantial portion of '
                    'this text.\n'
                    'Please check updates at: http://tanzil.net/updates/',
                    style: TextStyle(height: 1.6),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap:
                        () =>
                            _openSource('https://tanzil.net/docs/Text_License'),
                    child: Text(
                      'License page: https://tanzil.net/docs/Text_License',
                      style: linkStyle,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Translation Usage Information',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'QuranEnc-এর প্রকাশিত অনুবাদ ও টীকা তাদের নির্ধারিত শর্ত অনুযায়ী '
                    'উৎস ও সংস্করণ উল্লেখ করে ব্যবহার করা হয়েছে।',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => _openSource('https://quranenc.com/'),
                    child: Text('QuranEnc.com', style: linkStyle),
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

/// Decorative cover illustration only, independent of the reading position.
class _QuranResumeArt extends CustomPainter {
  const _QuranResumeArt();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.scale(size.width / 102, size.height / 58);
    final glow =
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0xCCFFCF53), Color(0x554B9657), Color(0x00000000)],
            stops: [0, .48, 1],
          ).createShader(
            Rect.fromCircle(center: const Offset(36, 29), radius: 44),
          );
    canvas.drawCircle(const Offset(36, 29), 44, glow);
    for (final point in const [
      Offset(10, 18),
      Offset(48, 12),
      Offset(77, 10),
    ]) {
      canvas.drawCircle(point, 1, Paint()..color = const Color(0xFFE6DCA0));
    }
    final amber = Paint()..color = const Color(0xFF6C350B);
    final gold = Paint()..color = const Color(0xFFE7A438);
    final light = Paint()..color = const Color(0xFFFFD86C);
    canvas.drawCircle(
      const Offset(27, 9),
      3.4,
      Paint()
        ..color = const Color(0xFFA7681B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
    canvas.drawPath(
      Path()
        ..moveTo(27, 11)
        ..lineTo(12, 25)
        ..lineTo(42, 25)
        ..close(),
      amber,
    );
    canvas.drawPath(
      Path()
        ..moveTo(28, 13)
        ..lineTo(22, 24)
        ..lineTo(38, 24)
        ..close(),
      gold,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(15, 24, 39, 52),
        const Radius.circular(4),
      ),
      amber,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTRB(18, 27, 36, 47),
        const Radius.circular(2),
      ),
      gold,
    );
    canvas.drawOval(const Rect.fromLTRB(21, 29, 33, 46), light);
    canvas.drawOval(
      const Rect.fromLTRB(25, 31, 29, 45),
      Paint()..color = const Color(0xFFFFF0B0),
    );
    canvas.drawRect(const Rect.fromLTRB(25.8, 25, 27.2, 48), amber);
    canvas.drawRect(const Rect.fromLTRB(12, 49, 42, 53), amber);
    final stand =
        Paint()
          ..color = const Color(0xFF783E16)
          ..strokeWidth = 4.5
          ..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(58, 45), const Offset(86, 55), stand);
    canvas.drawLine(const Offset(88, 42), const Offset(56, 55), stand);
    canvas.drawPath(
      Path()
        ..moveTo(43, 37)
        ..quadraticBezierTo(53, 28, 71, 40)
        ..quadraticBezierTo(86, 27, 97, 34)
        ..lineTo(94, 45)
        ..quadraticBezierTo(84, 43, 72, 49)
        ..quadraticBezierTo(56, 41, 45, 45)
        ..close(),
      amber,
    );
    final pages =
        Path()
          ..moveTo(44, 34)
          ..quadraticBezierTo(55, 28, 71, 39)
          ..quadraticBezierTo(85, 27, 96, 32)
          ..lineTo(92, 42)
          ..quadraticBezierTo(83, 40, 72, 46)
          ..quadraticBezierTo(59, 39, 47, 42)
          ..close();
    canvas.drawPath(pages, Paint()..color = const Color(0xFFFFDC85));
    canvas.drawPath(
      pages,
      Paint()
        ..color = const Color(0xFFFFEDAB)
        ..style = PaintingStyle.stroke,
    );
    final line =
        Paint()
          ..color = const Color(0xFF986335)
          ..strokeWidth = .75
          ..style = PaintingStyle.stroke;
    canvas.drawLine(const Offset(71, 39), const Offset(72, 46), line);
    for (var i = 0; i < 3; i++) {
      final y = i * 1.7;
      canvas.drawPath(
        Path()
          ..moveTo(49, 34 + y)
          ..quadraticBezierTo(59, 32 + y, 68, 40 + y),
        line,
      );
      canvas.drawPath(
        Path()
          ..moveTo(75, 39 + y)
          ..quadraticBezierTo(84, 33 + y, 91, 33 + y),
        line,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _QuranResumeArt oldDelegate) => false;
}
