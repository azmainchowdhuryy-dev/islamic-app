part of 'short_surahs_screen.dart';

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

Map<String, dynamic> _unpack(List<int> bytes) =>
    jsonDecode(utf8.decode(gzip.decode(bytes))) as Map<String, dynamic>;
int? _lastPart;
Map<String, dynamic>? _lastChapters;
Future<ShortSurah> _offlineChapter(int n) async {
  final part = const [
    3,
    6,
    10,
    15,
    19,
    23,
    27,
    35,
    39,
    47,
    56,
    73,
    85,
    114,
  ].firstWhere((end) => n <= end);
  if (_lastPart != part) {
    final buffer = await rootBundle.load('assets/data/mushaf_$part.json.gz');
    final chapters = await compute(
      _unpack,
      buffer.buffer.asUint8List(buffer.offsetInBytes, buffer.lengthInBytes),
    );
    _lastPart = part;
    _lastChapters = chapters;
  }
  final chapter = ShortSurah.fromJson(
    _lastChapters![n.toString()] as Map<String, dynamic>,
  );
  if (chapter.number != n ||
      chapter.ayahCount != _surahInfo(n).ayahCount ||
      chapter.verses.length != chapter.ayahCount ||
      chapter.verses.any(
        (v) =>
            v.arabic.trim().isEmpty ||
            v.translation.trim().isEmpty ||
            (v.translationEn ?? '').trim().isEmpty,
      )) {
    throw FormatException('Invalid offline surah $n');
  }
  return chapter;
}

Future<void> downloadAllSurahsForOffline({
  void Function(int completed, int total)? onProgress,
  bool includeEnglish = false,
}) async {
  for (var index = 0; index < _allSurahs.length; index++) {
    final surah = await _offlineChapter(_allSurahs[index].number);
    if (includeEnglish) await loadEnglishTranslationForSurah(surah);
    onProgress?.call(index + 1, _allSurahs.length);
  }
}

Future<ShortSurah> loadSurahByNumber(int number) async {
  if (number < 1 || number > 114) {
    throw RangeError.range(number, 1, 114, 'number');
  }
  if (number == 1 || number >= 90) {
    final short = await loadShortSurahs();
    return short[number == 1 ? 0 : number - 89];
  }
  return _offlineChapter(number);
}

Future<ShortSurah> loadEnglishTranslationForSurah(ShortSurah surah) async {
  if (surah.verses.every((v) => v.translationEn?.isNotEmpty == true))
    return surah;
  if (surah.verses.any((v) => v.sourceSurahNumber != null)) return surah;
  return _offlineChapter(surah.number);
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

List<ShortSurah>? _shortCache;
Future<List<ShortSurah>> loadShortSurahs() async {
  final cached = _shortCache;
  if (cached != null) return cached;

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
  return _shortCache = List.unmodifiable(surahs);
}
