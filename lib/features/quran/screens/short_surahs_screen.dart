import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/database/app_database.dart';

class ShortSurahVerse {
  const ShortSurahVerse({
    required this.number,
    required this.arabic,
    required this.translation,
    required this.translationNotes,
  });

  final int number;
  final String arabic;
  final String translation;
  final String translationNotes;

  factory ShortSurahVerse.fromJson(Map<String, dynamic> json) {
    return ShortSurahVerse(
      number: json['number'] as int,
      arabic: json['arabic'] as String,
      translation: json['translation'] as String,
      translationNotes: json['translation_notes'] as String? ?? '',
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
  final cleanTranslation =
      translation.replaceAll(RegExp(r'\s*\[[0-9০-৯]+\]'), '');
  return '$surahName | আয়াত ${toBengaliDigits(ayahNumber.toString())}\n'
      '$arabic\n\n'
      'বাংলা অর্থ: $cleanTranslation\n\n'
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

class ShortSurahsScreen extends StatefulWidget {
  const ShortSurahsScreen({super.key});

  @override
  State<ShortSurahsScreen> createState() => _ShortSurahsScreenState();
}

class _ShortSurahsScreenState extends State<ShortSurahsScreen> {
  late final Future<List<ShortSurah>> _surahs;

  @override
  void initState() {
    super.initState();
    _surahs = loadShortSurahs();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ছোট সূরা')),
      body: FutureBuilder<List<ShortSurah>>(
        future: _surahs,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('সূরার তথ্য লোড করা যায়নি। আবার চেষ্টা করুন।'),
              ),
            );
          }
          final surahs = snapshot.data!;
          final colorScheme = Theme.of(context).colorScheme;
          final isDark = Theme.of(context).brightness == Brightness.dark;
          final deepGreen = isDark ? const Color(0xFF0B3B36) : const Color(0xFF0F5132);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      deepGreen,
                      isDark ? const Color(0xFF14594D) : const Color(0xFF198754),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -8,
                      top: -12,
                      child: Icon(
                        Icons.auto_awesome,
                        size: 92,
                        color: Colors.white.withOpacity(0.10),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'আল-কুরআন',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          'পবিত্র কুরআনের নির্বাচিত ২৬টি সূরা',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.88),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            const Icon(Icons.menu_book_rounded, color: Colors.white, size: 19),
                            const SizedBox(width: 7),
                            Text(
                              'আরবি পাঠ  •  বাংলা অর্থ  •  তিলাওয়াত',
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.94),
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Row(
                  children: [
                    Text(
                      'সূরার তালিকা',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colorScheme.onSurface,
                          ),
                    ),
                    const Spacer(),
                    Text(
                      '${toBengaliDigits(surahs.length.toString())}টি সূরা',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              for (final surah in surahs)
                Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: Material(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ShortSurahDetailScreen(surah: surah),
                        ),
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: colorScheme.outlineVariant.withOpacity(0.65)),
                        ),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 44,
                              height: 44,
                              child: Stack(
                                alignment: Alignment.center,
                                children: [
                                  Transform.rotate(
                                    angle: 0.785398,
                                    child: Container(
                                      width: 31,
                                      height: 31,
                                      decoration: BoxDecoration(
                                        color: colorScheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    toBengaliDigits(surah.number.toString()),
                                    style: TextStyle(
                                      color: colorScheme.onPrimaryContainer,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    surah.nameBn,
                                    style: TextStyle(
                                      color: colorScheme.onSurface,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${toBengaliDigits(surah.ayahCount.toString())} আয়াত',
                                    style: TextStyle(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  surah.nameAr,
                                  textDirection: TextDirection.rtl,
                                  style: TextStyle(
                                    color: colorScheme.primary,
                                    fontSize: 21,
                                    fontFamily: 'Amiri',
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Icon(Icons.arrow_forward_ios_rounded,
                                    size: 12, color: colorScheme.onSurfaceVariant),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              const _SourceAttribution(),
            ],
          );
        },
      ),
    );
  }
}

class ShortSurahDetailScreen extends StatefulWidget {
  const ShortSurahDetailScreen({super.key, required this.surah});

  final ShortSurah surah;

  @override
  State<ShortSurahDetailScreen> createState() => _ShortSurahDetailScreenState();
}

class _ShortSurahDetailScreenState extends State<ShortSurahDetailScreen> {
  late final PageController _pageController;
  int _currentIndex = 0;
  bool _completed = false;
  bool _isBookmarked = false;
  bool _bookmarkLoading = false;
  bool _audioLoading = false;
  bool _autoPlayNextAyah = false;
  int _audioOperationId = 0;
  final AudioPlayer _audioPlayer = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;
  late final StreamSubscription<PlayerState> _playerStateSubscription;

  ShortSurahVerse get _currentVerse => widget.surah.verses[_currentIndex];
  String get _bookmarkId => '${widget.surah.number}:${_currentVerse.number}';
  String get _audioUrl => buildAyahAudioUrl(widget.surah.number, _currentVerse.number);

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadBookmark();
    _playerStateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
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

  Future<void> _shareAyah() async {
    final verse = _currentVerse;
    final text = buildAyahShareText(
      surahName: widget.surah.nameBn,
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
            Text(widget.surah.nameBn, style: const TextStyle(fontWeight: FontWeight.bold)),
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
                _loadBookmark();
              },
              itemBuilder: (context, index) {
                final verse = widget.surah.verses[index];
                final shortTafsir = buildShortTafsir(verse.translationNotes);
                return ListView(
                  key: ValueKey('${widget.surah.number}-$index'),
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
                                widget.surah.nameAr,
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
                          const SizedBox(height: 24),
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
                            toBengaliDigits(verse.translation.replaceAll(RegExp(r'\s*\[[0-9০-৯]+\]'), '')),
                            textAlign: TextAlign.center,
                            style: TextStyle(color: primaryText, fontSize: 23, height: 1.8, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                    if (shortTafsir.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: secondaryPanelBackground,
                          border: Border.all(color: panelBorder),
                          borderRadius: BorderRadius.circular(24),
                        ),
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
                            Material(
                              type: MaterialType.transparency,
                              child: ExpansionTile(
                                tilePadding: EdgeInsets.zero,
                                iconColor: secondaryText,
                                collapsedIconColor: secondaryText,
                                title: Text(
                                  'বিস্তারিত তাফসির ও টীকা',
                                  style: TextStyle(color: secondaryText, fontSize: 14),
                                ),
                                children: [
                                  SelectableText.rich(
                                    TextSpan(
                                      children: buildTranslationNoteSpans(
                                        verse.translationNotes,
                                        TextStyle(color: secondaryText, height: 1.6),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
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
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: panelBackground,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: panelBorder),
                    ),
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
