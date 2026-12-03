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
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'আরবি, আয়াতভিত্তিক বাংলা অর্থ',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'সূরা আল-ফাতিহাসহ ১৬টি সূরা। অফলাইনে পড়া যাবে।',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              for (final surah in surahs)
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 7,
                    ),
                    leading: CircleAvatar(
                      backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                      foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                      child: Text(toBengaliDigits(surah.number.toString())),
                    ),
                    title: Text(
                      surah.nameBn,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${surah.ayahCount} আয়াত'),
                    trailing: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          surah.nameAr,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(fontSize: 18),
                        ),
                        const Icon(Icons.chevron_right, size: 18),
                      ],
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ShortSurahDetailScreen(surah: surah),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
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
  final AudioPlayer _audioPlayer = AudioPlayer();
  PlayerState _playerState = PlayerState.stopped;

  ShortSurahVerse get _verse => widget.surah.verses[_currentIndex];

  String get _bookmarkId => '${widget.surah.number}:${_verse.number}';

  String get _audioUrl {
    final surah = widget.surah.number.toString().padLeft(3, '0');
    final ayah = _verse.number.toString().padLeft(3, '0');
    return 'https://verses.quran.com/Alafasy/mp3/$surah$ayah.mp3';
  }

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _loadBookmark();
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
  }

  Future<void> _loadBookmark() async {
    try {
      final saved = await AppDatabase.instance.isBookmarked('quran_ayah', _bookmarkId);
      if (mounted) setState(() => _isBookmarked = saved);
    } catch (_) {
      if (mounted) setState(() => _isBookmarked = false);
    }
  }

  Future<void> _toggleBookmark() async {
    if (_bookmarkLoading) return;
    setState(() => _bookmarkLoading = true);
    try {
      final next = !_isBookmarked;
      await AppDatabase.instance.setBookmarked(
        itemType: 'quran_ayah',
        itemId: _bookmarkId,
        bookmarked: next,
      );
      if (!mounted) return;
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('অডিও চালানো যাচ্ছে না। ইন্টারনেট সংযোগ পরীক্ষা করুন।')),
      );
    } finally {
      if (mounted) setState(() => _audioLoading = false);
    }
  }

  Future<void> _shareAyah() async {
    final text = '${widget.surah.nameBn} | আয়াত ${toBengaliDigits(_verse.number.toString())}\n'
        '${_verse.arabic}\n\n'
        'বাংলা অর্থ: ${_verse.translation.replaceAll(RegExp(r'\\s*\\[\\d+\\]'), '')}\n\n'
        'সূত্র: Noor: Prayer Times & Dua';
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
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  void _goToVerse(int index) {
    if (index < 0 || index >= widget.surah.verses.length) return;
    _audioPlayer.stop();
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
    final total = widget.surah.verses.length;
    final progress = (_currentIndex + 1) / total;

    return Scaffold(
      backgroundColor: const Color(0xFF061D19),
      appBar: AppBar(
        backgroundColor: const Color(0xFF06382F),
        foregroundColor: Colors.white,
        centerTitle: true,
        title: Column(
          children: [
            Text(widget.surah.nameBn, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(
              '${toBengaliDigits(total.toString())} আয়াত',
              style: const TextStyle(fontSize: 12, color: Color(0xFFB8D8CE)),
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
                border: Border.all(color: const Color(0xFF087A5A)),
                borderRadius: BorderRadius.circular(22),
                color: const Color(0xFF082B24),
              ),
              child: Row(
                children: [
                  Text(
                    '${toBengaliDigits((_currentIndex + 1).toString())} / ${toBengaliDigits(total.toString())}',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 9,
                        backgroundColor: const Color(0xFF16483B),
                        valueColor: const AlwaysStoppedAnimation(Color(0xFF20C879)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${(progress * 100).round()}%',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: total,
              onPageChanged: (index) {
                _audioPlayer.stop();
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
                      padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B3028),
                        border: Border.all(color: const Color(0xFF125B46)),
                        borderRadius: BorderRadius.circular(26),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: const Color(0xFF087A5A),
                                borderRadius: BorderRadius.circular(24),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                child: Text(
                                  'আয়াত ${toBengaliDigits(verse.number.toString())}',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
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
                              style: const TextStyle(
                                fontSize: 32,
                                height: 2.0,
                                color: Colors.white,
                                fontFamily: 'Amiri',
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          const Divider(color: Color(0xFF286252)),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              IconButton.filledTonal(
                                tooltip: _playerState == PlayerState.playing ? 'অডিও থামান' : 'অডিও চালান',
                                onPressed: _audioLoading ? null : _toggleAudio,
                                icon: _audioLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2),
                                      )
                                    : Icon(_playerState == PlayerState.playing
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'মিশারি রাশিদ আল-আফাসি',
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: const Color(0xFFB8D8CE),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'তিলাওয়াত: Quran Foundation, Alafasy',
                            style: TextStyle(color: Color(0xFF8FAFA5), fontSize: 11),
                          ),
                          const SizedBox(height: 20),
                          Text(
                            'বাংলা অর্থ',
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: const Color(0xFF20C879),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            toBengaliDigits(verse.translation.replaceAll(RegExp(r'\\s*\\[\\d+\\]'), '')),
                            style: const TextStyle(color: Colors.white, fontSize: 23, height: 1.8),
                          ),
                        ],
                      ),
                    ),
                    if (shortTafsir.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: const Color(0xFF0C3B30),
                          border: Border.all(color: const Color(0xFF176B50)),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              children: [
                                Icon(Icons.lightbulb_outline, color: Color(0xFFFFC928)),
                                SizedBox(width: 10),
                                Text(
                                  'সংক্ষিপ্ত তাফসির',
                                  style: TextStyle(
                                    color: Color(0xFFFFC928),
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              toBengaliDigits(shortTafsir),
                              style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.7),
                            ),
                            ExpansionTile(
                              tilePadding: EdgeInsets.zero,
                              iconColor: Colors.white70,
                              collapsedIconColor: Colors.white70,
                              title: const Text(
                                'বিস্তারিত তাফসির ও টীকা',
                                style: TextStyle(color: Colors.white70, fontSize: 14),
                              ),
                              children: [
                                SelectableText.rich(
                                  TextSpan(
                                    children: buildTranslationNoteSpans(
                                      verse.translationNotes,
                                      const TextStyle(color: Color(0xFFD4E5DF), height: 1.6),
                                    ),
                                  ),
                                ),
                              ],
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
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _currentIndex == 0 ? null : () => _goToVerse(_currentIndex - 1),
                      icon: const Icon(Icons.chevron_left),
                      label: const Text('পূর্ববর্তী'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0xFF176B50)),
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
                        foregroundColor: _completed ? const Color(0xFF20C879) : Colors.white,
                        side: BorderSide(color: _completed ? const Color(0xFF20C879) : const Color(0xFF176B50)),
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
                        backgroundColor: const Color(0xFF087A5A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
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

class _PronunciationGuidance extends StatelessWidget {
  const _PronunciationGuidance();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'উচ্চারণ ও মাখরাজের সহায়ক নির্দেশনা',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'বাংলা হরফে আরবি ধ্বনির সব পার্থক্য প্রকাশ করা যায় না। তাই যাচাইকৃত শিক্ষক-প্রস্তুত বাংলা উচ্চারণ যুক্ত না হওয়া পর্যন্ত অনুমানভিত্তিক উচ্চারণ দেখানো হচ্ছে না।',
            ),
            const SizedBox(height: 8),
            const Text('মাখরাজের সাধারণ স্মরণিকা:'),
            const SizedBox(height: 6),
            const _MakhrajReminderRow(
              arabicLetters: 'ء هـ ع ح غ خ',
              description: 'গলার বিভিন্ন স্থান থেকে উচ্চারিত হয়।',
            ),
            const _MakhrajReminderRow(
              arabicLetters: 'ق',
              description: 'জিহ্বার পেছন ও তালুর সংযোগস্থল থেকে উচ্চারিত হয়।',
            ),
            const _MakhrajReminderRow(
              arabicLetters: 'ف',
              description: 'নিচের ঠোঁট ও ওপরের দাঁতের সংযোগে উচ্চারিত হয়।',
            ),
            const _MakhrajReminderRow(
              arabicLetters: 'ب م',
              description: 'দুই ঠোঁটের সাহায্যে উচ্চারিত হয়।',
            ),
            const SizedBox(height: 8),
            Text(
              'শুদ্ধ তিলাওয়াত শেখার জন্য যোগ্য শিক্ষকের কাছে শুনে ও পড়ে সংশোধন করুন।',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MakhrajReminderRow extends StatelessWidget {
  const _MakhrajReminderRow({
    required this.arabicLetters,
    required this.description,
  });

  final String arabicLetters;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: Text(
                arabicLetters,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              description,
              textDirection: TextDirection.ltr,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(height: 1.5),
            ),
          ),
        ],
      ),
    );
  }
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
