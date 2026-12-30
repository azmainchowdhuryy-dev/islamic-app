import '../../../core/localization/name_glosses.dart';
import '../../../core/localization/noori_labels.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/services/prefs.dart';
import '../../../core/time/bangladesh_clock.dart';
import '../../../core/time/prayer_clock.dart';
import '../../home/models/home_city.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../widgets/ibadah_tracker_dashboard.dart';

class _Name {
  final int number;
  final String arabic, transliteration, bn, en;
  const _Name(this.number, this.arabic, this.transliteration, this.bn, this.en);
}

const _names = <_Name>[
  _Name(1, 'اللَّهُ', 'Allah', 'আল্লাহ', 'Allah'),
  _Name(
    2,
    'الرَّحْمَٰنُ',
    'Ar-Rahman',
    'পরম করুণাময়',
    'The Most Compassionate',
  ),
  _Name(3, 'الرَّحِيمُ', 'Ar-Raheem', 'অতি দয়ালু', 'The Most Merciful'),
  _Name(4, 'الْمَلِكُ', 'Al-Malik', 'সর্বময় অধিপতি', 'The King'),
  _Name(5, 'الْقُدُّوسُ', 'Al-Quddus', 'পবিত্রতম', 'The Most Holy'),
  _Name(
    6,
    'السَّلَامُ',
    'As-Salam',
    'শান্তি ও নিরাপত্তার উৎস',
    'The Source of Peace',
  ),
  _Name(
    7,
    'الْمُؤْمِنُ',
    'Al-Mumin',
    'নিরাপত্তা দানকারী',
    'The Giver of Security',
  ),
  _Name(8, 'الْمُهَيْمِنُ', 'Al-Muhaymin', 'সর্বতত্ত্বাবধায়ক', 'The Guardian'),
  _Name(9, 'الْعَزِيزُ', 'Al-Aziz', 'মহাপরাক্রমশালী', 'The Almighty'),
  _Name(10, 'الْجَبَّارُ', 'Al-Jabbar', 'মহাপ্রতাপশালী', 'The Compeller'),
  _Name(11, 'الْمُتَكَبِّرُ', 'Al-Mutakabbir', 'সুমহান', 'The Supreme'),
  _Name(12, 'الْخَالِقُ', 'Al-Khaliq', 'সৃষ্টিকর্তা', 'The Creator'),
  _Name(13, 'الْبَارِئُ', 'Al-Bari', 'উদ্ভাবনকারী', 'The Originator'),
  _Name(14, 'الْمُصَوِّرُ', 'Al-Musawwir', 'আকৃতি দানকারী', 'The Fashioner'),
  _Name(
    15,
    'الْغَفَّارُ',
    'Al-Ghaffar',
    'বারবার ক্ষমাকারী',
    'The All-Forgiving',
  ),
  _Name(16, 'الْقَهَّارُ', 'Al-Qahhar', 'প্রবল পরাক্রমশালী', 'The Subduer'),
  _Name(17, 'الْوَهَّابُ', 'Al-Wahhab', 'মহাদাতা', 'The Bestower'),
  _Name(18, 'الرَّزَّاقُ', 'Ar-Razzaq', 'রিজিকদাতা', 'The Provider'),
  _Name(
    19,
    'الْفَتَّاحُ',
    'Al-Fattah',
    'উন্মুক্তকারী ও ফয়সালাকারী',
    'The Opener',
  ),
  _Name(20, 'الْعَلِيمُ', 'Al-Alim', 'সর্বজ্ঞ', 'The All-Knowing'),
  _Name(21, 'الْقَابِضُ', 'Al-Qabid', 'সংকুচিতকারী', 'The Withholder'),
  _Name(22, 'الْبَاسِطُ', 'Al-Basit', 'প্রশস্তকারী', 'The Expander'),
  _Name(23, 'الْخَافِضُ', 'Al-Khafid', 'অবনতকারী', 'The Abaser'),
  _Name(24, 'الرَّافِعُ', 'Ar-Rafi', 'উন্নতকারী', 'The Exalter'),
  _Name(25, 'الْمُعِزُّ', 'Al-Muizz', 'সম্মানদাতা', 'The Honorer'),
  _Name(26, 'الْمُذِلُّ', 'Al-Mudhill', 'অপমানিতকারী', 'The Humiliator'),
  _Name(27, 'السَّمِيعُ', 'As-Sami', 'সর্বশ্রোতা', 'The All-Hearing'),
  _Name(28, 'الْبَصِيرُ', 'Al-Basir', 'সর্বদ্রষ্টা', 'The All-Seeing'),
  _Name(29, 'الْحَكَمُ', 'Al-Hakam', 'বিচারক', 'The Judge'),
  _Name(30, 'الْعَدْلُ', 'Al-Adl', 'পরিপূর্ণ ন্যায়বিচারক', 'The Just'),
  _Name(
    31,
    'اللَّطِيفُ',
    'Al-Latif',
    'সূক্ষ্মদর্শী ও অনুগ্রহশীল',
    'The Subtle',
  ),
  _Name(32, 'الْخَبِيرُ', 'Al-Khabir', 'সর্ববিষয়ে অবহিত', 'The All-Aware'),
  _Name(33, 'الْحَلِيمُ', 'Al-Halim', 'পরম সহনশীল', 'The Forbearing'),
  _Name(34, 'الْعَظِيمُ', 'Al-Azim', 'মহামহিমান্বিত', 'The Magnificent'),
  _Name(35, 'الْغَفُورُ', 'Al-Ghafur', 'পরম ক্ষমাশীল', 'The Forgiving'),
  _Name(36, 'الشَّكُورُ', 'Ash-Shakur', 'গুণগ্রাহী', 'The Appreciative'),
  _Name(37, 'الْعَلِيُّ', 'Al-Ali', 'সুউচ্চ', 'The Most High'),
  _Name(38, 'الْكَبِيرُ', 'Al-Kabir', 'সুমহান', 'The Most Great'),
  _Name(39, 'الْحَفِيظُ', 'Al-Hafiz', 'সংরক্ষণকারী', 'The Preserver'),
  _Name(40, 'الْمُقِيتُ', 'Al-Muqit', 'জীবনোপকরণ দানকারী', 'The Sustainer'),
  _Name(41, 'الْحَسِيبُ', 'Al-Hasib', 'হিসাব গ্রহণকারী', 'The Reckoner'),
  _Name(42, 'الْجَلِيلُ', 'Al-Jalil', 'মহিমান্বিত', 'The Majestic'),
  _Name(43, 'الْكَرِيمُ', 'Al-Karim', 'মহানুভব', 'The Generous'),
  _Name(44, 'الرَّقِيبُ', 'Ar-Raqib', 'সর্বক্ষণ পর্যবেক্ষক', 'The Watchful'),
  _Name(45, 'الْمُجِيبُ', 'Al-Mujib', 'দোয়া কবুলকারী', 'The Responsive'),
  _Name(
    46,
    'الْوَاسِعُ',
    'Al-Wasi',
    'অসীম প্রাচুর্যের অধিকারী',
    'The All-Encompassing',
  ),
  _Name(47, 'الْحَكِيمُ', 'Al-Hakim', 'প্রজ্ঞাময়', 'The All-Wise'),
  _Name(48, 'الْوَدُودُ', 'Al-Wadud', 'পরম স্নেহশীল', 'The Most Loving'),
  _Name(49, 'الْمَجِيدُ', 'Al-Majid', 'মহাগৌরবময়', 'The Glorious'),
  _Name(50, 'الْبَاعِثُ', 'Al-Baith', 'পুনরুত্থানকারী', 'The Resurrector'),
  _Name(51, 'الشَّهِيدُ', 'Ash-Shahid', 'সর্বসাক্ষী', 'The Witness'),
  _Name(52, 'الْحَقُّ', 'Al-Haqq', 'চিরসত্য', 'The Truth'),
  _Name(
    53,
    'الْوَكِيلُ',
    'Al-Wakil',
    'পরম নির্ভরযোগ্য কর্মবিধায়ক',
    'The Trustee',
  ),
  _Name(54, 'الْقَوِيُّ', 'Al-Qawiyy', 'পরম শক্তিধর', 'The All-Strong'),
  _Name(55, 'الْمَتِينُ', 'Al-Matin', 'সুদৃঢ়', 'The Firm'),
  _Name(
    56,
    'الْوَلِيُّ',
    'Al-Waliyy',
    'অভিভাবক ও সাহায্যকারী',
    'The Protecting Friend',
  ),
  _Name(
    57,
    'الْحَمِيدُ',
    'Al-Hamid',
    'সকল প্রশংসার অধিকারী',
    'The Praiseworthy',
  ),
  _Name(
    58,
    'الْمُحْصِي',
    'Al-Muhsi',
    'সবকিছুর হিসাব সংরক্ষণকারী',
    'The Accounter',
  ),
  _Name(59, 'الْمُبْدِئُ', 'Al-Mubdi', 'প্রথমবার সৃষ্টিকারী', 'The Originator'),
  _Name(60, 'الْمُعِيدُ', 'Al-Muid', 'পুনরায় সৃষ্টিকারী', 'The Restorer'),
  _Name(61, 'الْمُحْيِي', 'Al-Muhyi', 'জীবনদানকারী', 'The Giver of Life'),
  _Name(62, 'الْمُمِيتُ', 'Al-Mumit', 'মৃত্যুদানকারী', 'The Bringer of Death'),
  _Name(63, 'الْحَيُّ', 'Al-Hayy', 'চিরঞ্জীব', 'The Ever-Living'),
  _Name(
    64,
    'الْقَيُّومُ',
    'Al-Qayyum',
    'সর্বসত্তার ধারক',
    'The Self-Subsisting',
  ),
  _Name(65, 'الْوَاجِدُ', 'Al-Wajid', 'অভাবমুক্ত', 'The Finder'),
  _Name(66, 'الْمَاجِدُ', 'Al-Majid', 'মহামর্যাদাশীল', 'The Noble'),
  _Name(67, 'الْوَاحِدُ', 'Al-Wahid', 'এক ও অদ্বিতীয়', 'The One'),
  _Name(68, 'الصَّمَدُ', 'As-Samad', 'অমুখাপেক্ষী', 'The Eternal Refuge'),
  _Name(69, 'الْقَادِرُ', 'Al-Qadir', 'সর্বক্ষমতাবান', 'The All-Powerful'),
  _Name(
    70,
    'الْمُقْتَدِرُ',
    'Al-Muqtadir',
    'পূর্ণ ক্ষমতার অধিকারী',
    'The Omnipotent',
  ),
  _Name(71, 'الْمُقَدِّمُ', 'Al-Muqaddim', 'অগ্রসরকারী', 'The Expediter'),
  _Name(72, 'الْمُؤَخِّرُ', 'Al-Muakhkhir', 'পিছিয়ে দানকারী', 'The Delayer'),
  _Name(73, 'الْأَوَّلُ', 'Al-Awwal', 'অনাদি', 'The First'),
  _Name(74, 'الْآخِرُ', 'Al-Akhir', 'অনন্ত', 'The Last'),
  _Name(75, 'الظَّاهِرُ', 'Az-Zahir', 'প্রকাশ্য', 'The Manifest'),
  _Name(76, 'الْبَاطِنُ', 'Al-Batin', 'অপ্রকাশ্য', 'The Hidden'),
  _Name(77, 'الْوَالِي', 'Al-Wali', 'সর্বময় কর্তৃত্বশীল', 'The Governor'),
  _Name(78, 'الْمُتَعَالِي', 'Al-Mutaali', 'সবার ঊর্ধ্বে', 'The Most Exalted'),
  _Name(79, 'الْبَرُّ', 'Al-Barr', 'পরম কল্যাণকারী', 'The Source of Goodness'),
  _Name(
    80,
    'التَّوَّابُ',
    'At-Tawwab',
    'তওবা কবুলকারী',
    'The Accepter of Repentance',
  ),
  _Name(
    81,
    'الْمُنْتَقِمُ',
    'Al-Muntaqim',
    'ন্যায়সঙ্গত প্রতিফলদাতা',
    'The Avenger',
  ),
  _Name(82, 'الْعَفُوُّ', 'Al-Afuww', 'পাপ মোচনকারী', 'The Pardoner'),
  _Name(83, 'الرَّؤُوفُ', 'Ar-Rauf', 'পরম স্নেহশীল', 'The Most Kind'),
  _Name(
    84,
    'مَالِكُ الْمُلْكِ',
    'Malik-ul-Mulk',
    'সমগ্র রাজত্বের মালিক',
    'Owner of Sovereignty',
  ),
  _Name(
    85,
    'ذُو الْجَلَالِ وَالْإِكْرَامِ',
    'Dhul-Jalali wal-Ikram',
    'মহিমা ও সম্মানের অধিকারী',
    'Lord of Majesty and Honor',
  ),
  _Name(
    86,
    'الْمُقْسِطُ',
    'Al-Muqsit',
    'ন্যায় প্রতিষ্ঠাকারী',
    'The Equitable',
  ),
  _Name(87, 'الْجَامِعُ', 'Al-Jami', 'একত্রকারী', 'The Gatherer'),
  _Name(
    88,
    'الْغَنِيُّ',
    'Al-Ghani',
    'অভাবমুক্ত ও অমুখাপেক্ষী',
    'The Self-Sufficient',
  ),
  _Name(89, 'الْمُغْنِي', 'Al-Mughni', 'অভাবমোচনকারী', 'The Enricher'),
  _Name(90, 'الْمَانِعُ', 'Al-Mani', 'নিবারণকারী', 'The Preventer'),
  _Name(
    91,
    'الضَّارُّ',
    'Ad-Darr',
    'ক্ষতি সংঘটনের ক্ষমতার অধিকারী',
    'The Distresser',
  ),
  _Name(92, 'النَّافِعُ', 'An-Nafi', 'উপকারকারী', 'The Benefactor'),
  _Name(93, 'النُّورُ', 'An-Nur', 'আলো', 'The Light'),
  _Name(94, 'الْهَادِي', 'Al-Hadi', 'পথপ্রদর্শক', 'The Guide'),
  _Name(
    95,
    'الْبَدِيعُ',
    'Al-Badi',
    'অতুলনীয় স্রষ্টা',
    'The Incomparable Originator',
  ),
  _Name(96, 'الْبَاقِي', 'Al-Baqi', 'চিরস্থায়ী', 'The Everlasting'),
  _Name(
    97,
    'الْوَارِثُ',
    'Al-Warith',
    'চূড়ান্ত উত্তরাধিকারী',
    'The Inheritor',
  ),
  _Name(
    98,
    'الرَّشِيدُ',
    'Ar-Rashid',
    'সঠিক পথপ্রদর্শক',
    'The Guide to the Right Path',
  ),
  _Name(99, 'الصَّبُورُ', 'As-Sabur', 'অসীম ধৈর্যশীল', 'The Patient'),
];

const _prayers = [
  ('fajr', 'ফজর', 'Fajr'),
  ('dhuhr', 'যোহর', 'Dhuhr'),
  ('asr', 'আসর', 'Asr'),
  ('maghrib', 'মাগরিব', 'Maghrib'),
  ('isha', 'এশা', 'Isha'),
];

const _additionalPrayers = [
  ('tahajjud', 'তাহাজ্জুদ', 'Tahajjud'),
  ('duha', 'চাশত (দুহা)', 'Duha'),
  ('witr', 'বিতর', 'Witr'),
];

const _dailyAmal = [
  ('quran', 'কুরআন তিলাওয়াত', 'Read the Quran'),
  ('morning', 'সকালের যিকির', 'Morning adhkar'),
  ('evening', 'সন্ধ্যার যিকির', 'Evening adhkar'),
  ('charity', 'সদকা', 'Give charity'),
  ('parents', 'মা-বাবার খেদমত', 'Care for parents'),
  ('istighfar', 'ইস্তিগফার', 'Seek forgiveness'),
];

enum IbadahToolsSection { all, prayers, dailyAmal, names }

class IbadahToolsScreen extends ConsumerStatefulWidget {
  final IbadahToolsSection section;

  const IbadahToolsScreen({super.key, this.section = IbadahToolsSection.all});

  @override
  ConsumerState<IbadahToolsScreen> createState() => _IbadahToolsScreenState();
}

class _IbadahToolsScreenState extends ConsumerState<IbadahToolsScreen> {
  String _query = '';
  bool _favoritesOnly = false;
  final _searchController = TextEditingController();
  String _dateKey = '';
  late DateTime _today;
  String? _timeZone;
  Timer? _dayWatcher;
  Future<void> _preferenceWriteQueue = Future<void>.value();
  Set<String> _donePrayers = {};
  Set<String> _doneAdditionalPrayers = {};
  Set<String> _doneAmal = {};
  Set<int> _favorites = {};

  @override
  void initState() {
    super.initState();
    _timeZone = _selectedZone();
    _today = _localDate();
    _dateKey = _makeDateKey(_today);
    _load();
    _dayWatcher = Timer.periodic(
      const Duration(minutes: 1),
      (_) => _refreshForNewDay(),
    );
  }

  String _makeDateKey(DateTime date) =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  String? _selectedZone() {
    final id = ref.read(sharedPrefsProvider).getString('home_city') ?? 'dhaka';
    return ref
        .read(homeCitiesProvider)
        .valueOrNull
        ?.where((city) => city.id == id)
        .firstOrNull
        ?.timeZone;
  }

  DateTime _localDate() =>
      prayerDate(prayerClock(ref.read(appClockProvider)(), _timeZone));

  void _refreshForNewDay() {
    if (!mounted) return;
    _timeZone = _selectedZone();
    final nextToday = _localDate();
    final nextDateKey = _makeDateKey(nextToday);
    if (nextDateKey == _dateKey) return;
    setState(() {
      _today = nextToday;
      _dateKey = nextDateKey;
      _donePrayers = {};
      _doneAdditionalPrayers = {};
      _doneAmal = {};
    });
    _load();
  }

  @override
  void dispose() {
    _dayWatcher?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final dateKey = _dateKey;
    final p = ref.read(sharedPrefsProvider);
    if (!mounted) return;
    final validPrayerKeys = _prayers.map((item) => item.$1).toSet();
    final validAdditionalKeys =
        _additionalPrayers.map((item) => item.$1).toSet();
    final validAmalKeys = _dailyAmal.map((item) => item.$1).toSet();
    final savedFavorites = p.getStringList('asma_favorites') ?? [];
    if (!mounted || dateKey != _dateKey) return;
    setState(() {
      _donePrayers =
          (p.getStringList('prayer_tracker_$dateKey') ?? [])
              .where(validPrayerKeys.contains)
              .toSet();
      _doneAdditionalPrayers =
          (p.getStringList('additional_prayer_tracker_$dateKey') ?? [])
              .where(validAdditionalKeys.contains)
              .toSet();
      _doneAmal =
          (p.getStringList('daily_amal_$dateKey') ?? [])
              .where(validAmalKeys.contains)
              .toSet();
      _favorites =
          savedFavorites
              .map((value) => int.tryParse(value))
              .whereType<int>()
              .where((number) => number >= 1 && number <= 99)
              .toSet();
    });
  }

  Future<void> _saveStringList(String key, List<String> values) async {
    final prefs = ref.read(sharedPrefsProvider);
    final write = _preferenceWriteQueue.catchError((_) {}).then<void>((
      _,
    ) async {
      await prefs.setStringList(key, values);
    });
    _preferenceWriteQueue = write;
    await write;
  }

  Future<void> _toggle(String key, String prefKey) async {
    final current = prefKey.startsWith('prayer') ? _donePrayers : _doneAmal;
    final next = Set<String>.from(current);
    if (!next.add(key)) next.remove(key);
    setState(() {
      if (prefKey.startsWith('prayer')) {
        _donePrayers = next;
      } else {
        _doneAmal = next;
      }
    });
    try {
      await _saveStringList(prefKey, next.toList());
    } catch (_) {
      // Keep the updated checklist visible if local storage is temporarily unavailable.
    }
  }

  Future<void> _toggleAdditionalPrayer(String key) async {
    final prefKey = 'additional_prayer_tracker_$_dateKey';
    final next = Set<String>.from(_doneAdditionalPrayers);
    if (!next.add(key)) next.remove(key);
    setState(() => _doneAdditionalPrayers = next);
    try {
      await _saveStringList(prefKey, next.toList());
    } catch (_) {
      // Keep the checklist usable if local storage is temporarily unavailable.
    }
  }

  Future<void> _toggleFavorite(int number) async {
    final next = Set<int>.from(_favorites);
    if (!next.add(number)) next.remove(number);
    setState(() => _favorites = next);
    try {
      await _saveStringList(
        'asma_favorites',
        next.map((e) => e.toString()).toList(),
      );
    } catch (_) {
      // Keep the current screen responsive if local storage is temporarily unavailable.
    }
  }

  Future<void> _openSection(IbadahToolsSection section) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => IbadahToolsScreen(section: section)),
    );
    if (mounted) {
      _refreshForNewDay();
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(homeCitiesProvider, (_, next) {
      if (next.hasValue) _refreshForNewDay();
    });
    final strings = ref.watch(stringsProvider);
    final bn = strings.lang == 'bn';
    switch (widget.section) {
      case IbadahToolsSection.prayers:
      case IbadahToolsSection.dailyAmal:
        final prayer = widget.section == IbadahToolsSection.prayers;
        return IbadahTrackerDashboard(
          kind:
              prayer ? IbadahTrackerKind.prayers : IbadahTrackerKind.dailyAmal,
          screenTitle:
              prayer
                  ? (bn ? 'ইবাদত ট্র্যাকার' : 'Worship Tracker')
                  : (bn ? 'দৈনিক আমল' : 'Daily Amal'),
          strings: strings,
          date: _today,
          items: prayer ? _prayers : _dailyAmal,
          completed: prayer ? _donePrayers : _doneAmal,
          additionalPrayers: prayer ? _additionalPrayers : const [],
          additionalCompleted: prayer ? _doneAdditionalPrayers : const {},
          onToggleAdditional: prayer ? _toggleAdditionalPrayer : null,
          onToggle:
              (key) => _toggle(
                key,
                prayer ? 'prayer_tracker_$_dateKey' : 'daily_amal_$_dateKey',
              ),
        );
      case IbadahToolsSection.all:
        return _buildOverview(strings);
      case IbadahToolsSection.names:
        return _buildNames(strings);
    }
  }

  Widget _buildOverview(AppStrings strings) {
    final bn = strings.lang == 'bn';
    final date = strings.digits('${_today.day}/${_today.month}/${_today.year}');
    return Scaffold(
      backgroundColor: noorEmerald,
      appBar: noorMasthead(title: bn ? 'আমার আমল' : 'My Amal'),
      body: SafeArea(
        top: false,
        child: ListView(
          key: const Key('ibadah_overview_dashboard'),
          padding: const EdgeInsets.fromLTRB(13, 8, 13, 24),
          children: [
            _OverviewHero(
              icon: Icons.dashboard_customize_outlined,
              headline:
                  bn ? 'আজকের ইবাদতের অগ্রগতি' : 'Today’s worship progress',
              description:
                  bn
                      ? 'নামাজ ও দৈনিক আমলের ব্যক্তিগত হিসাব, এক জায়গায়।'
                      : 'Your personal prayer and daily amal logs in one place.',
              badge: date,
            ),
            const SizedBox(height: 15),
            _OverviewTile(
              key: const Key('ibadah_overview_prayer'),
              title: bn ? 'নামাজ ট্র্যাকার' : 'Prayer Tracker',
              note:
                  bn
                      ? 'পাঁচ ওয়াক্ত ও অন্যান্য নামাজের হিসাব'
                      : 'Log the five daily prayers and other prayers',
              icon: Icons.mosque_outlined,
              count: strings.digits(
                '${_donePrayers.length} / ${_prayers.length}',
              ),
              progress: _donePrayers.length / _prayers.length,
              onTap: () => _openSection(IbadahToolsSection.prayers),
            ),
            const SizedBox(height: 8),
            _OverviewTile(
              key: const Key('ibadah_overview_amal'),
              title: bn ? 'দৈনিক আমল' : 'Daily Amal',
              note: bn ? 'আজকের আমলের তালিকা' : 'Today’s amal checklist',
              icon: Icons.checklist_rounded,
              count: strings.digits(
                '${_doneAmal.length} / ${_dailyAmal.length}',
              ),
              progress: _doneAmal.length / _dailyAmal.length,
              accent: const Color(0xFF9DDCBB),
              onTap: () => _openSection(IbadahToolsSection.dailyAmal),
            ),
            const SizedBox(height: 18),
            NooriText(
              bn ? 'আরও জানুন' : 'Explore',
              style: const TextStyle(
                color: noorGold,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 7),
            _OverviewTile(
              key: const Key('ibadah_overview_names'),
              title: bn ? 'আল্লাহর ৯৯ নাম' : '99 Names of Allah',
              note:
                  bn
                      ? 'আরবি নাম, উচ্চারণ, অর্থ ও প্রিয় তালিকা'
                      : 'Arabic names, meanings and favourites',
              icon: Icons.menu_book_outlined,
              onTap: () => _openSection(IbadahToolsSection.names),
            ),
          ],
        ),
      ),
    );
  }

  String _queryKey(String value) => value
      .toLowerCase()
      .replaceAll(RegExp(r'[\u0640\u064B-\u065F\u0670]'), '')
      .replaceAll(RegExp(r"['’\-\s]+"), '');

  Widget _buildNames(AppStrings strings) {
    final bn = strings.lang == 'bn';
    final q = _queryKey(_query);
    final visible =
        _names.where((name) {
          if (_favoritesOnly && !_favorites.contains(name.number)) return false;
          return q.isEmpty ||
              [
                name.arabic,
                name.transliteration,
                name.bn,
                name.en,
                nameGloss(name.number,strings.lang) ?? name.en,
                '${name.number}',
                strings.digits(name.number),
              ].any((value) => _queryKey(value).contains(q));
        }).toList();
    return Scaffold(
      backgroundColor: noorEmerald,
      appBar: noorMasthead(title: bn ? 'আল্লাহর ৯৯ নাম' : '99 Names of Allah'),
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: CustomScrollView(
              key: const Key('asma_names_library'),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(13, 8, 13, 9),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _AsmaLibraryHero(
                          title:
                              bn
                                  ? 'আল্লাহর সুন্দর নামসমূহ'
                                  : 'The beautiful names of Allah',
                          subtitle:
                              bn
                                  ? 'আরবি নাম • উচ্চারণ • বাংলা অর্থ'
                                  : 'Arabic text • transliteration • meaning',
                          offlineLabel:
                              bn ? 'অফলাইনেও পড়ুন' : 'Available offline',
                          number: strings.digits(_names.length),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                  textDirection: writingDirection(Localizations.localeOf(context).languageCode),
                          key: const Key('asma_name_search'),
                          controller: _searchController,
                          style: const TextStyle(color: noorIvory),
                          cursorColor: noorGold,
                          onChanged: (text) => setState(() => _query = text),
                          decoration: InputDecoration(
                            hintText:
                                bn
                                    ? 'নাম বা অর্থ খুঁজুন'
                                    : extraLabel(strings.lang, 'Search name or meaning'),
                            hintStyle: const TextStyle(
                              color: Color(0xFFBDD7C8),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 13,
                              horizontal: 12,
                            ),
                            filled: true,
                            fillColor: const Color(0xFF0E3D30),
                            prefixIcon: const Icon(
                              Icons.search,
                              color: noorGold,
                            ),
                            suffixIcon:
                                _query.isEmpty
                                    ? null
                                    : IconButton(
                                      tooltip:
                                          bn ? 'খোঁজ মুছুন' : 'Clear search',
                                      icon: const Icon(
                                        Icons.close,
                                        color: noorIvory,
                                      ),
                                      onPressed: () {
                                        _searchController.clear();
                                        setState(() => _query = '');
                                      },
                                    ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: const BorderSide(
                                color: Color(0xFFA78F56),
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: const BorderSide(
                                color: noorGold,
                                width: 1.6,
                              ),
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xFF062B21),
                            border: Border.all(color: const Color(0xFF416B59)),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: _nameFilter(
                                    icon: Icons.format_list_bulleted_rounded,
                                    label: bn ? 'সব নাম' : 'All names',
                                    selected: !_favoritesOnly,
                                    onSelected:
                                        () => setState(
                                          () => _favoritesOnly = false,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: _nameFilter(
                                    icon: Icons.favorite_border_rounded,
                                    label:
                                        bn
                                            ? 'প্রিয় • ${strings.digits(_favorites.length)}'
                                            : 'Favourites • ${_favorites.length}',
                                    selected: _favoritesOnly,
                                    onSelected:
                                        () => setState(
                                          () => _favoritesOnly = true,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 3),
                        UiCaption(
                          bn
                              ? 'দেখানো হচ্ছে ${strings.digits(visible.length)} / ${strings.digits(_names.length)}'
                              : 'Showing ${visible.length} / ${_names.length}',
                          key: const Key('asma_names_count'),
                          style: const TextStyle(
                            color: Color(0xFFCFE3D6),
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 5),
                        _namesSources(context, bn),
                      ],
                    ),
                  ),
                ),
                if (visible.isEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.all(15),
                    sliver: SliverToBoxAdapter(
                      child: NooriText(
                        _favoritesOnly && _favorites.isEmpty
                            ? (bn
                                ? 'এখনো কোনো নাম প্রিয় তালিকায় নেই।'
                                : 'No saved favourite names yet.')
                            : (bn
                                ? 'মিল আছে এমন নাম পাওয়া যায়নি।'
                                : 'No matching names.'),
                        style: const TextStyle(color: noorIvory, fontSize: 15),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(13, 0, 13, 22),
                    sliver: SliverList.builder(
                      itemCount: visible.length,
                      itemBuilder:
                          (context, index) =>
                              _nameTile(visible[index], strings),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _nameFilter({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onSelected,
  }) {
    final color = selected ? noorGold : noorIvory;
    final border = BorderRadius.circular(10);
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      onTap: onSelected,
      child: ExcludeSemantics(
        child: Material(
          type: MaterialType.transparency,
          child: Ink(
            decoration: BoxDecoration(
              color: selected ? const Color(0xFF235440) : Colors.transparent,
              border: Border.all(
                color: selected ? const Color(0xFFB89A54) : Colors.transparent,
              ),
              borderRadius: border,
            ),
            child: InkWell(
              onTap: onSelected,
              borderRadius: border,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 44),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 6,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: color, size: 17),
                      const SizedBox(width: 5),
                      Flexible(
                        child: UiCaption(
                          label,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: color,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _namesSources(BuildContext context, bool bn) => Theme(
    data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
    child: ExpansionTile(
      key: const Key('asma_source_notes'),
      tilePadding: EdgeInsets.zero,
      collapsedIconColor: noorGold,
      iconColor: noorGold,
      leading: const Icon(Icons.info_outline, color: noorGold, size: 19),
      title: UiCaption(
        bn ? 'তথ্যসূত্র ও তালিকা সম্পর্কে' : 'Sources and notes',
        style: const TextStyle(
          color: noorGold,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
      ),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      childrenPadding: const EdgeInsets.only(bottom: 8),
      children: [
        NooriText(
          bn
              ? '৯৯ নামের মূল হাদিস সহিহ। প্রচলিত নির্দিষ্ট তালিকাটির বর্ণনা ও সনদ নিয়ে মুহাদ্দিসদের আলোচনা আছে।'
              : 'The hadith affirming 99 names is authentic. Scholars have discussed the transmission of the customary list.',
          style: const TextStyle(color: noorIvory, height: 1.45, fontSize: 13),
        ),
        const SizedBox(height: 7),
        NooriText(
          bn
              ? 'সূরা আল-আ‘রাফ ৭:১৮০, সূরা আল-হাশর ৫৯:২৪, সহিহ বুখারি ২৭৩৬। প্রচলিত তালিকা: জামি‘ আত-তিরমিজি ৩৫০৭।'
              : 'Quran 7:180, 59:24 and Sahih al-Bukhari 2736. Customary list: Jami at-Tirmidhi 3507.',
          style: const TextStyle(color: noorGold, height: 1.4, fontSize: 12),
        ),
      ],
    ),
  );

  Widget _nameTile(_Name name, AppStrings strings) {
    final bn = strings.lang == 'bn';
    final favorite = _favorites.contains(name.number);
    return Container(
      key: Key('asma_name_${name.number}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(10, 10, 7, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: favorite ? const Color(0xFF164737) : const Color(0xFF0E3C2F),
        border: Border.all(
          color: favorite ? const Color(0xFFC3A65F) : const Color(0xFF3F725D),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DecoratedBox(
            key: Key('asma_index_${name.number}'),
            decoration: BoxDecoration(
              color: const Color(0xFF092F25),
              border: Border.all(color: const Color(0xFF807449)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SizedBox.square(
              dimension: 35,
              child: Center(
                child: NooriText(
                  strings.digits(name.number),
                  style: const TextStyle(
                    color: noorGold,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final arabic = NooriText(
                  name.arabic,
                  key: Key('asma_arabic_${name.number}'),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    color: noorGold,
                    fontSize: 24,
                    height: 1.45,
                  ),
                );
                final explanation = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    NooriText(
                      name.transliteration,
                      key: Key('asma_pronunciation_${name.number}'),
                      textAlign: TextAlign.start,
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 14,
                        height: 1.35,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    NooriText(
                      bn ? name.bn : nameGloss(name.number,strings.lang) ?? name.en,
                      key: Key('asma_meaning_${name.number}'),
                      textAlign: TextAlign.start,
                      style: const TextStyle(
                        color: Color(0xFFCFE3D7),
                        fontSize: 13,
                        height: 1.45,
                      ),
                    ),
                  ],
                );
                final paired =
                    constraints.maxWidth >= 242 &&
                    MediaQuery.textScalerOf(context).scale(16) <= 20;
                return paired
                    ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: explanation),
                        const SizedBox(width: 11),
                        Expanded(
                          flex: 5,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 1),
                            child: arabic,
                          ),
                        ),
                      ],
                    )
                    : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        arabic,
                        const SizedBox(height: 5),
                        explanation,
                      ],
                    );
              },
            ),
          ),
          const SizedBox(width: 5),
          IconButton(
            key: Key('asma_favorite_${name.number}'),
            tooltip:
                favorite
                    ? (bn ? 'প্রিয় তালিকা থেকে সরান' : 'Remove favourite')
                    : (bn ? 'প্রিয় তালিকায় রাখুন' : 'Save favourite'),
            icon: Icon(
              favorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: favorite ? noorGold : const Color(0xFFDAEADF),
              size: 21,
            ),
            onPressed: () => _toggleFavorite(name.number),
          ),
        ],
      ),
    );
  }
}

class _AsmaLibraryHero extends StatelessWidget {
  const _AsmaLibraryHero({
    required this.title,
    required this.subtitle,
    required this.offlineLabel,
    required this.number,
  });

  final String title, subtitle, offlineLabel, number;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(20),
    child: Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFAD935C)),
        borderRadius: BorderRadius.circular(20),
        image: const DecorationImage(
          image: AssetImage('assets/images/noor_emerald_mosque.webp'),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
        ),
      ),
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xF90B3F2F), Color(0xE9063225), Color(0x70052A20)],
            stops: [0, .46, 1],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiCaption(
                      title,
                      style: const TextStyle(
                        color: noorGold,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    UiCaption(
                      subtitle,
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 8),
                    UiCaption(
                      offlineLabel,
                      style: const TextStyle(
                        color: Color(0xFFD3E6DA),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (MediaQuery.sizeOf(context).width >= 350 &&
                  MediaQuery.textScalerOf(context).scale(16) <= 20) ...[
                const SizedBox(width: 8),
                ExcludeSemantics(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0xC00A3426),
                      shape: BoxShape.circle,
                      border: Border.fromBorderSide(
                        BorderSide(color: Color(0xFFCBAA60)),
                      ),
                    ),
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: NooriText(
                          number,
                          style: const TextStyle(
                            color: noorGold,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

class _OverviewHero extends StatelessWidget {
  const _OverviewHero({
    required this.headline,
    required this.description,
    required this.icon,
    required this.badge,
  });

  final String headline, description, badge;
  final IconData icon;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(21),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFA38A55)),
        borderRadius: BorderRadius.circular(21),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: Padding(
              padding: EdgeInsets.all(1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage('assets/images/noor_emerald_mosque.webp'),
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFD0B3F2F),
                        Color(0xE50A372A),
                        Color(0x34083125),
                      ],
                      stops: [0, .5, 1],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, size: 23, color: noorGold),
                    const SizedBox(width: 7),
                    Expanded(
                      child: NooriText(
                        headline,
                        style: const TextStyle(
                          color: noorGold,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                UiCaption(
                  description,
                  style: const TextStyle(color: noorIvory, fontSize: 13),
                ),
                const SizedBox(height: 9),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xD90B3528),
                    border: Border.all(color: const Color(0xFF6D997E)),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    child: NooriText(
                      badge,
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _OverviewTile extends StatelessWidget {
  const _OverviewTile({
    super.key,
    required this.title,
    required this.note,
    required this.icon,
    required this.onTap,
    this.count,
    this.progress,
    this.accent = noorGold,
  });

  final String title, note;
  final String? count;
  final double? progress;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    type: MaterialType.transparency,
    child: Ink(
      decoration: noorPanel(radius: 15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            children: [
              Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .15),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SizedBox.square(
                      dimension: 38,
                      child: Icon(icon, color: accent, size: 22),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        UiCaption(
                          title,
                          style: const TextStyle(
                            color: noorIvory,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        NooriText(
                          note,
                          style: const TextStyle(
                            color: Color(0xFFCBDFD3),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (count case final countLabel?)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: UiCaption(
                        countLabel,
                        style: TextStyle(
                          color: accent,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  Icon(Icons.chevron_right_rounded, color: accent, size: 20),
                ],
              ),
              if (progress case final completion?) ...[
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: completion,
                    minHeight: 5,
                    color: accent,
                    backgroundColor: const Color(0xFF385A4F),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}
