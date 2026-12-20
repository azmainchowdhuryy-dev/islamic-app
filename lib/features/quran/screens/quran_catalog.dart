part of 'short_surahs_screen.dart';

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
