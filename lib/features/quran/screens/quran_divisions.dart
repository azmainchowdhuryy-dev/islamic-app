part of 'short_surahs_screen.dart';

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
