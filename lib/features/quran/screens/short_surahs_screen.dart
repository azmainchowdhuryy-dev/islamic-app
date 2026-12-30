import '../../../shared/widgets/noor_season_panel.dart';
import '../../settings/screens/reading_month.dart' show readingLabel;
import '../../../shared/widgets/companion.dart';
import '../../../core/services/companion_schedule.dart' show numericInput;
import '../../../core/localization/noori_labels.dart';
import '../../../core/services/app_health.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show PointerDeviceKind;

import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../widgets/quran_streak_dialog.dart';
import '../../../shared/widgets/noor_emerald_style.dart';

import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../shared/widgets/content_actions.dart';
import 'package:flutter/foundation.dart' show compute;
import 'package:url_launcher/url_launcher.dart';

import '../../../core/database/app_database.dart';
import '../../settings/services/quran_activity_tracker.dart';
import '../services/surah_audio_download_service.dart';

part 'quran_offline_reader.dart';
part 'quran_text_notes.dart';
part 'quran_divisions.dart';
part 'quran_catalog.dart';
part 'quran_reader.dart';
part 'quran_reader_controls.dart';
part 'quran_sources.dart';
part 'quran_search.dart';
part 'quran_plan.dart';
part 'quran_topics.dart';
part 'quran_practice.dart';

class ShortSurahsScreen extends StatefulWidget {
  final bool backActive;
  final VoidCallback? onRootBack;

  const ShortSurahsScreen({super.key, this.backActive = true, this.onRootBack});
  @override
  State<ShortSurahsScreen> createState() => _ShortSurahsScreenState();
}

enum _QuranBrowseTab { surah, juz, page }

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
    _refreshDownloadedAudio();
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

  bool _catalogHusary = false;
  Future<void> _refreshDownloadedAudio() async {
    final prefs = await SharedPreferences.getInstance();
    final voice = prefs.getBool('quran_reciter_husary') ?? false;
    final results = await Future.wait(
      _allSurahs.map(
        (surah) => SurahAudioDownloadService.instance.isDownloaded(
          surah.number,
          husary: voice,
        ),
      ),
    );
    if (!mounted) return;
    setState(() {
      _catalogHusary = voice;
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
        husary: _catalogHusary,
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
          content: NooriText(
            '${info.number}. ${info.displayName} অডিও অফলাইনে সংরক্ষণ হয়েছে।',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NooriText(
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
  final _browse = ScrollController();

  void _switchTab(_QuranBrowseTab tab) {
    // The tools above the tabs can occupy several rows on a small screen.
    // Return to the search field when changing between surah, juz and page.
    if (_browse.hasClients) _browse.jumpTo(0);
    FocusScope.of(context).unfocus();
    setState(() {
      _selectedTab = tab;
      _query.clear();
    });
  }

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
        includeEnglish: true,
        onProgress: (completed, total) {
          if (mounted) setState(() => _downloadedSurahs = completed);
        },
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: NooriText(
            bn
                ? '১১৪টি সূরার আরবি পাঠ ও বাংলা অর্থ অফলাইনে প্রস্তুত। ইংরেজি অর্থও অফলাইনে আছে। অডিও আলাদা করে নামাতে হবে.'
                : 'Arabic text and both translations for all 114 surahs are ready offline. Audio is a separate download.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: NooriText(
            bn
                ? 'অফলাইন পাঠ যাচাই করা যায়নি। অ্যাপ হালনাগাদ করুন।'
                : 'Offline verification failed. Please update Noori.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _downloadingAll = false);
    }
  }

  Future<void> _openDivision(int number, {required bool isJuz}) async {
    final isEnglish = Localizations.localeOf(context).languageCode != 'bn';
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
    } catch (_) {
      AppHealth.record('reader');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: NooriText(
            _label(context, 'Offline text unavailable. Update Noori.'),
          ),
        ),
      );
    }
  }

  Future<void> _openSurah(_SurahInfo info, {int ayah = 1}) async {
    final isEnglish = Localizations.localeOf(context).languageCode != 'bn';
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
      AppHealth.record('reader');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: NooriText(
            _label(context, 'Offline text unavailable. Update Noori.'),
          ),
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
    _browse.dispose();
    _query.dispose();
    super.dispose();
  }

  String _number(int n, bool bn) =>
      bn ? toBengaliDigits(n.toString()) : n.toString();

  void _search() {
    final ref = parseAyahSearch(_query.text);
    if (ref != null) {
      _openSurah(_surahInfo(ref.$1), ayah: ref.$2);
      return;
    }
    openN(context, AyahSearch(query: _query.text));
  }

  bool _matches(_SurahInfo info, String query) =>
      '${info.name} ${info.displayNameBn} ${info.number} ${_number(info.number, true)}'
          .toLowerCase()
          .contains(query);

  @override
  Widget build(BuildContext context) {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    final singleColumn =
        MediaQuery.sizeOf(context).width < 350 ||
        MediaQuery.textScalerOf(context).scale(12) >= 14;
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
        title: _label(context, 'Al Quran'),
        actions: [
          IconButton(
            key: const Key('quran_catalog_sources'),
            tooltip: _label(context, 'Sources'),
            onPressed: () => _sources(context),
            icon: const Icon(Icons.menu_book_outlined),
          ),
          IconButton(
            key: const Key('quran_download_all'),
            tooltip:
                bn
                    ? 'অফলাইনে ১১৪ সূরা যাচাই করুন'
                    : 'Check all 114 offline surahs',
            onPressed: _downloadingAll ? null : _downloadAllSurahs,
            icon: const Icon(Icons.download_for_offline_outlined),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          key: const Key('quran_browse_scroll'),
          controller: _browse,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Column(
                  children: [
                    TextField(
                      textDirection: writingDirection(
                        Localizations.localeOf(context).languageCode,
                      ),
                      key: const Key('quran_browse_search'),
                      controller: _query,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) {
                        if (isSurah) _search();
                      },
                      onChanged: (_) => setState(() {}),
                      style: const TextStyle(color: noorIvory),
                      decoration: InputDecoration(
                        isDense: true,
                        hintText: switch (_selectedTab) {
                          _QuranBrowseTab.surah => _label(
                            context,
                            'Search surah',
                          ),
                          _QuranBrowseTab.juz => _label(context, 'Juz number'),
                          _QuranBrowseTab.page => _label(
                            context,
                            'Page number',
                          ),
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
                    if (isSurah)
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          for (final (icon, name, tap)
                              in <(IconData, String, VoidCallback)>[
                                (
                                  Icons.manage_search,
                                  _searchTitle(context),
                                  _search,
                                ),
                                (
                                  Icons.flag_outlined,
                                  planTitle(context),
                                  () => openN(context, const KhatamScreen()),
                                ),
                                (
                                  Icons.category_outlined,
                                  topicsTitle(context),
                                  () => openN(context, const QuranTopics()),
                                ),
                                (
                                  Icons.headphones,
                                  audioTitle(context),
                                  () async {
                                    await openN(context, const AudioLibrary());
                                    if (mounted) _refreshDownloadedAudio();
                                  },
                                ),
                              ])
                            TextButton.icon(
                              onPressed: tap,
                              icon: Icon(icon, size: 18),
                              label: NooriText(name),
                              style: TextButton.styleFrom(
                                foregroundColor: noorGold,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 4,
                                ),
                              ),
                            ),
                        ],
                      ),
                    const SizedBox(height: 10),
                    DecoratedBox(
                      decoration: noorPanel(radius: 18),
                      child: Row(
                        children: [
                          _buildTab(
                            _label(context, 'Surah'),
                            _QuranBrowseTab.surah,
                          ),
                          _buildTab(
                            _label(context, 'Juz'),
                            _QuranBrowseTab.juz,
                          ),
                          _buildTab(
                            _label(context, 'Page'),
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
                      NooriText(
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
            if (empty && isSurah)
              SliverToBoxAdapter(
                child: Center(
                  child: TextButton.icon(
                    icon: const Icon(Icons.search, color: noorGold),
                    onPressed: _search,
                    label: NooriText(
                      '${_searchTitle(context)} · $query',
                      style: const TextStyle(color: noorIvory),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              )
            else if (empty)
              SliverToBoxAdapter(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: NooriText(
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
                    crossAxisCount: singleColumn ? 1 : 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    mainAxisExtent:
                        (isSurah ? (singleColumn ? 101.0 : 94.0) : 65.0) +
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
          _switchTab(_QuranBrowseTab.surah);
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
          onTap: () => _switchTab(tab),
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
            child: UiCaption(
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
                      NooriText(
                        location == null
                            ? (_label(context, 'Start reading'))
                            : (_label(context, 'Continue reading')),
                        style: const TextStyle(
                          color: noorGold,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      UiCaption(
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
            child: NooriText(
              '${juz ? (_label(context, 'Juz')) : (_label(context, 'Page'))} ${_number(n, bn)}',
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
                    NooriText(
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
                UiCaption(
                  bn ? info.displayNameBn : info.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: noorIvory,
                    fontWeight: FontWeight.w800,
                    height: 1.15,
                  ),
                ),
                UiCaption(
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
