part of 'short_surahs_screen.dart';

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
  bool _focus = false, _sepia = false, _loadedSaved = false;
  String? _extraLang, _translationChoice;
  ShortSurah? _englishChapter;
  ShortSurahVerse _englishFor(ShortSurahVerse verse) {
    final chapter = _englishChapter;
    if (verse.translationEn != null ||
        chapter == null ||
        verse.number < 1 ||
        verse.number > chapter.verses.length)
      return verse;
    return chapter.verses[verse.number - 1];
  }

  String _arabicFamily = 'Amiri';
  bool _translationError = false;
  Map<int, List<(String, String)>> _meanings = {};
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _selectTranslation();
  }

  void _selectTranslation() {
    final lang =
        _translationChoice ?? Localizations.localeOf(context).languageCode;
    if (_extraLang == lang) return;
    _extraLang = lang;
    _meanings = {};
    _translationError = false;
    if (lang != 'bn' &&
        !translationSources.containsKey(lang) &&
        _englishChapter == null &&
        widget.surah.verses.any((v) => v.translationEn == null) &&
        widget.surah.verses.every((v) => v.sourceSurahNumber == null) &&
        widget.surah.number >= 1 &&
        widget.surah.number <= 114 &&
        widget.surah.verses.length ==
            _surahInfo(widget.surah.number).ayahCount) {
      withEnglishIfAvailable(widget.surah).then((loaded) {
        if (mounted &&
            _extraLang == lang &&
            loaded.number == widget.surah.number) {
          setState(() {
            _englishChapter = loaded;
          });
        }
      });
    }
    if (translationSources.containsKey(lang)) {
      final ids =
          widget.surah.verses
              .map((v) => v.sourceSurahNumber ?? widget.surah.number)
              .toSet();
      loadExtraMeanings(lang, ids).then(
        (data) {
          if (mounted && _extraLang == lang) setState(() => _meanings = data);
        },
        onError: (Object e) {
          if (mounted && _extraLang == lang)
            setState(() => _translationError = true);
        },
      );
    }
  }

  Future<void> _practice() async {
    final s = _currentSurahNumber, a = _currentVerse.number;
    _playingAyahIndex = null;
    await _withAudio((_) async {
      await _activePlayer?.stop();
      _offlineAudioActive = false;
    });
    try {
      final text = await loadSurahByNumber(s);
      if (mounted) await openN(context, HifzScreen(text, a, _husary));
    } catch (_) {
      if (mounted)
        messageN(
          context,
          _label(context, 'Offline text unavailable. Update Noori.'),
        );
    }
  }

  Future<void> _visit() async {
    await _saveQuranLocation(_currentSurahNumber, _currentVerse.number);
    if (_loadedSaved) return;
    _loadedSaved = true;
    final saved = await QuranActivityTracker.instance.readAyahsBySurah();
    if (mounted) setState(() => _readAyahs = saved);
  }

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
  bool? _compactAudio;

  double? _pinchStartDistance;
  double _pinchStartScale = 1;
  final _readerTouches = <int, Offset>{};

  bool get _isPinching => _readerTouches.length >= 2;
  int _audioOperationId = 0;
  AudioPlayer? _activePlayer;
  AudioPlayer get _audioPlayer => _activePlayer ??= _createPlayer();
  AudioPlayer _createPlayer() {
    final player = widget.createAudioPlayer?.call() ?? AudioPlayer();
    _playerStateSubscription = player.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _playerState = state);
    });
    _audioCompletionSubscription = player.onPlayerComplete.listen(
      (_) => _onAudioComplete(),
    );
    return player;
  }

  PlayerState _playerState = PlayerState.stopped;
  StreamSubscription<PlayerState>? _playerStateSubscription;
  StreamSubscription<void>? _audioCompletionSubscription;

  ShortSurahVerse get _currentVerse => widget.surah.verses[_currentIndex];
  int get _currentSurahNumber =>
      _currentVerse.sourceSurahNumber ?? widget.surah.number;
  String get _currentSurahNameBn => getBengaliSurahName(_currentSurahNumber);
  String get _bookmarkId => '$_currentSurahNumber:${_currentVerse.number}';
  Timer? _sleep;
  bool _husary = false;
  String get _audioUrl =>
      _husary
          ? 'https://everyayah.com/data/Husary_128kbps/${_currentSurahNumber.toString().padLeft(3, "0")}${_currentVerse.number.toString().padLeft(3, "0")}.mp3'
          : buildAyahAudioUrl(_currentSurahNumber, _currentVerse.number);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _currentIndex =
        (widget.initialAyah - 1)
            .clamp(0, widget.surah.verses.length - 1)
            .toInt();
    _pageController = PageController(initialPage: _currentIndex);

    unawaited(_loadAutoplay());
    unawaited(_loadSelectedReciter());
    _loadBookmark();

    // The underlying catalog may still be mounted while this route builds.
    // Publish its resume card update only after both routes finish this frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_visit());
    });
    QuranActivityTracker.instance.startReading();
  }

  Future<void> _loadSelectedReciter() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _arabicFamily = prefs.getString('reader_arabic_family') ?? 'Amiri';
      _translationChoice = prefs.getString('reader_translation');
      _selectTranslation();
      _husary = prefs.getBool('quran_reciter_husary') ?? false;
      _sepia = prefs.getBool('quran_reader_sepia') ?? false;
    });
    await _loadOfflineSurahAudio();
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
    if (!mounted) return;
    if (_offlineAudioActive) {
      _offlineAudioActive = false;
      unawaited(
        QuranActivityTracker.instance.recordSurahListening(widget.surah.number),
      );
      return;
    }
    if (_playingAyahIndex != _currentIndex) return;
    unawaited(
      QuranActivityTracker.instance.recordListening(
        _currentSurahNumber,
        _currentVerse.number,
      ),
    );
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
        final english = Localizations.localeOf(context).languageCode != 'bn';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NooriText(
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
    await tracker.recordAyah(
      verse.sourceSurahNumber ?? widget.surah.number,
      verse.number,
    );
    final progress = await tracker.readAyahsBySurah();
    if (!mounted) return;
    setState(() => _readAyahs = progress);
    if (_streakDialogVisible || ModalRoute.of(context)?.isCurrent == false)
      return;
    final notice = await tracker.consumeTodayStreakNotice();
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
    final voice = _husary;
    final available = await SurahAudioDownloadService.instance.isDownloaded(
      widget.surah.number,
      husary: voice,
    );
    if (mounted && voice == _husary)
      setState(() => _hasOfflineSurahAudio = available);
  }

  Future<void> _downloadCurrentSurahAudio() async {
    if (_audioDownloading || _hasOfflineSurahAudio) return;
    if (widget.surah.verses.any((verse) => verse.sourceSurahNumber != null)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NooriText(
            'A single-surah audio download is not available for Juz or page reading. Download the surah from the Surah list.',
          ),
        ),
      );
      return;
    }
    setState(() => _audioDownloading = true);
    try {
      await SurahAudioDownloadService.instance.download(
        widget.surah.number,
        husary: _husary,
      );
      if (!mounted) return;
      setState(() => _hasOfflineSurahAudio = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NooriText(
            'Full-surah audio has been saved for offline listening.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NooriText(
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
      if (_offlineAudioActive && _activePlayer?.state == PlayerState.playing) {
        await _audioPlayer.pause();
      } else if (_offlineAudioActive &&
          _activePlayer?.state == PlayerState.paused) {
        await _audioPlayer.resume();
      } else {
        final file = await SurahAudioDownloadService.instance.fileForSurah(
          chapterNumber,
          husary: _husary,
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
          content: NooriText(
            next ? 'আয়াতটি বুকমার্কে সংরক্ষিত হয়েছে।' : 'Bookmark removed.',
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NooriText('Could not save the bookmark. Please try again.'),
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
      await _recordAyahAndCheckMilestone(_currentVerse);
      if (!mounted) return;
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
            content: NooriText(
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
      final english = Localizations.localeOf(context).languageCode != 'bn';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: NooriText(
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
        _activePlayer?.state == PlayerState.playing ||
        _activePlayer?.state == PlayerState.paused;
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
    unawaited(_visit());
    unawaited(_loadBookmark());
  }

  String? _englishSummaryFor(ShortSurahVerse verse) =>
      _englishFor(verse).translationEn == null &&
              verse.number == widget.initialAyah
          ? widget.initialAyahEnglishSummary
          : null;

  Future<void> _chooseFont() async {
    final family = await showDialog<String>(
      context: context,
      builder:
          (c) => SimpleDialog(
            children: [
              for (final f in ['Amiri', 'serif', 'sans-serif'])
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, f),
                  child: Column(
                    children: [
                      Text(
                        Localizations.localeOf(c).languageCode == 'bn'
                            ? const {
                              'Amiri': 'ডিফল্ট',
                              'serif': 'সেরিফ',
                              'sans-serif': 'স্যান্স সেরিফ',
                            }[f]!
                            : f == 'Amiri'
                            ? 'Default'
                            : f,
                      ),
                      Text(
                        _currentVerse.arabic,
                        maxLines: 2,
                        overflow: TextOverflow.fade,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(fontFamily: f, fontSize: 26),
                      ),
                    ],
                  ),
                ),
            ],
          ),
    );
    if (family == null || !mounted) return;
    setState(() => _arabicFamily = family);
    await (await SharedPreferences.getInstance()).setString(
      'reader_arabic_family',
      family,
    );
  }

  Future<void> _chooseTranslation() async {
    final choice = await showDialog<String>(
      context: context,
      builder:
          (c) => SimpleDialog(
            title: Text(readingLabel(c, 10)),
            children: [
              for (final e
                  in {
                    '': readingLabel(c, 11),
                    'bn': 'বাংলা',
                    'en': 'English',
                    'hi': 'हिन्दी',
                    'ur': 'اردو',
                    'id': 'Bahasa Indonesia',
                    'ms': 'Bahasa Melayu',
                    'tr': 'Türkçe',
                    'fr': 'Français',
                  }.entries)
                SimpleDialogOption(
                  onPressed: () => Navigator.pop(c, e.key),
                  child: Text(e.value),
                ),
            ],
          ),
    );
    if (choice == null || !mounted) return;
    final prefs = await SharedPreferences.getInstance();
    if (choice.isEmpty) {
      await prefs.remove('reader_translation');
    } else {
      await prefs.setString('reader_translation', choice);
    }
    if (mounted)
      setState(() {
        _translationChoice = choice.isEmpty ? null : choice;
        _selectTranslation();
      });
  }

  Future<void> _shareAyah() async {
    final verse = _currentVerse;
    final isEnglish = _extraLang != 'bn';
    final summary = isEnglish ? _englishSummaryFor(verse) : null;
    final englishTranslation = _englishFor(verse).translationEn;
    final useBengali =
        isEnglish &&
        (englishTranslation == null || englishTranslation.trim().isEmpty) &&
        summary == null;
    final translated = _meanings[_currentSurahNumber]?[verse.number - 1];
    if (translationSources.containsKey(_extraLang) && translated == null)
      return;
    final text =
        translated != null
            ? '$_bookmarkId\n${verse.arabic}\n${translated.$1}\n${translated.$2}\n${translationCredit(_extraLang!)}'
            : buildAyahShareText(
              surahName:
                  isEnglish
                      ? _allSurahs[_currentSurahNumber - 1].displayName
                      : _currentSurahNameBn,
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
      await shareSource(
        context,
        '${isEnglish ? _surahInfo(_currentSurahNumber).displayName : _currentSurahNameBn} · $_currentSurahNumber:${verse.number}',
        verse.arabic,
        translated?.$1 ??
            (!isEnglish || useBengali
                ? verse.translation
                : summary ?? englishTranslation!),
        translated != null
            ? translationCredit(_extraLang!)
            : 'Quran · $_currentSurahNumber:${verse.number}',
        path: 'quran/$_currentSurahNumber/${verse.number}',
        customText: text,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: NooriText('Could not share. Please try again.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    QuranActivityTracker.instance.stopReading();
    ++_audioOperationId;
    _sleep?.cancel();
    _playerStateSubscription?.cancel();
    _audioCompletionSubscription?.cancel();
    _pageController.dispose();
    final player = _activePlayer;
    if (player != null) unawaited(_audioQueue.whenComplete(player.dispose));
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
                        NooriText(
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
    final dark = !_sepia && Theme.of(context).brightness == Brightness.dark;
    final english = Localizations.localeOf(context).languageCode != 'bn';
    final paper =
        _sepia
            ? const Color(0xFFF5E4BC)
            : dark
            ? const Color(0xFF0D231C)
            : const Color(0xFFEDE6D8);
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
    final compactAudio =
        _compactAudio ??
        (MediaQuery.sizeOf(context).height < 700 ||
            MediaQuery.textScalerOf(context).scale(14) > 16);
    final canDownload = widget.surah.verses.every(
      (verse) => verse.sourceSurahNumber == null,
    );

    return Scaffold(
      key: const Key('quran_reader_scaffold'),
      backgroundColor: paper,
      appBar:
          _focus
              ? null
              : AppBar(
                toolbarHeight: 50,
                backgroundColor: paper,
                foregroundColor: ink,
                surfaceTintColor: Colors.transparent,
                scrolledUnderElevation: 0,
                actions: [
                  IconButton(
                    tooltip: trN(context, 'পূর্ণ পর্দা', 'Full screen'),
                    onPressed: () => setState(() => _focus = true),
                    icon: const Icon(Icons.fullscreen),
                  ),
                  IconButton(
                    key: const Key('reader_toggle_audio_size'),
                    tooltip:
                        compactAudio
                            ? _label(context, 'Show audio controls')
                            : _label(context, 'Compact player'),
                    icon: Icon(
                      compactAudio
                          ? Icons.unfold_more_rounded
                          : Icons.unfold_less_rounded,
                    ),
                    onPressed:
                        () => setState(() => _compactAudio = !compactAudio),
                  ),
                  IconButton(
                    tooltip:
                        _isBookmarked
                            ? (english ? 'Remove bookmark' : 'বুকমার্ক সরান')
                            : (english ? 'Bookmark' : 'বুকমার্ক'),
                    onPressed: _bookmarkLoading ? null : _toggleBookmark,
                    icon: Icon(
                      _isBookmarked ? Icons.bookmark : Icons.bookmark_border,
                    ),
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
                        case 'arabicFont':
                          _chooseFont();
                        case 'translation':
                          _chooseTranslation();
                        case 'shareChapter':
                          final info = _surahInfo(_currentSurahNumber);
                          shareSource(
                            context,
                            english ? info.displayName : info.displayNameBn,
                            widget.surah.number == _currentSurahNumber
                                ? widget.surah.nameAr
                                : '',
                            '',
                            'Quran · $_currentSurahNumber',
                            path: 'quran/$_currentSurahNumber',
                          );
                        case 'practice':
                          _practice();
                        case 'report':
                          reportN(
                            context,
                            'Quran $_bookmarkId · ${_extraLang}',
                            publisher:
                                translationSources.containsKey(_extraLang)
                                    ? translationUrl(
                                      _extraLang!,
                                      _currentSurahNumber,
                                    )
                                    : null,
                          );
                        case 'sepia':
                          setState(() => _sepia = !_sepia);
                          SharedPreferences.getInstance().then(
                            (p) => p.setBool('quran_reader_sepia', _sepia),
                          );
                        case 'storage':
                          openN(context, const AudioLibrary()).then((_) {
                            if (mounted) _loadOfflineSurahAudio();
                          });
                        case 'voice':
                          _husary = !_husary;
                          _hasOfflineSurahAudio = false;
                          _playingAyahIndex = null;
                          _loadOfflineSurahAudio();
                          unawaited(
                            SharedPreferences.getInstance().then(
                              (prefs) => prefs.setBool(
                                'quran_reciter_husary',
                                _husary,
                              ),
                            ),
                          );
                          unawaited(
                            _withAudio((_) async {
                              await _activePlayer?.stop();
                              if (mounted)
                                setState(() => _offlineAudioActive = false);
                            }),
                          );
                        case 'sleep':
                          _sleep?.cancel();
                          setState(() {});
                        case 'sleep_10':
                        case 'sleep_20':
                        case 'sleep_30':
                        case 'sleep_45':
                        case 'sleep_60':
                          _sleep?.cancel();
                          final minutes = int.parse(value.substring(6));
                          _sleep = Timer(Duration(minutes: minutes), () {
                            if (mounted)
                              unawaited(
                                _withAudio((_) async {
                                  await _activePlayer?.stop();
                                }),
                              );
                          });
                          setState(() {});
                        case 'offline':
                          if (_hasOfflineSurahAudio) {
                            _playOfflineSurahAudio();
                          } else {
                            _downloadCurrentSurahAudio();
                          }
                        case 'sources':
                          Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const QuranSources(),
                            ),
                          );
                      }
                    },
                    itemBuilder:
                        (context) => [
                          PopupMenuItem(
                            value: 'arabicFont',
                            child: UiCaption(
                              english ? 'Arabic typeface' : 'আরবি ফন্ট',
                            ),
                          ),
                          PopupMenuItem(
                            value: 'translation',
                            child: Text(readingLabel(context, 10)),
                          ),
                          PopupMenuItem(
                            value: 'shareChapter',
                            child: UiCaption(
                              english ? 'Share surah' : 'সূরা শেয়ার করুন',
                            ),
                          ),
                          PopupMenuItem(
                            value: 'practice',
                            child: NooriText(hifzTitle(context)),
                          ),
                          CheckedPopupMenuItem(
                            value: 'sepia',
                            checked: _sepia,
                            child: NooriText(trN(context, 'সেপিয়া', 'Sepia')),
                          ),
                          PopupMenuItem(
                            value: 'storage',
                            child: NooriText(audioTitle(context)),
                          ),
                          PopupMenuItem(
                            value: 'report',
                            child: NooriText(reportLabel(context)),
                          ),
                          PopupMenuItem(
                            value: 'voice',
                            enabled: !_audioDownloading,
                            child: UiCaption(
                              _husary
                                  ? (english
                                      ? 'Stream Alafasy'
                                      : 'আয়াত শুনুন • আলাফাসি')
                                  : (english
                                      ? 'Stream Al-Husary'
                                      : 'আয়াত শুনুন • আল-হুসারি'),
                            ),
                          ),
                          for (final minutes in [10, 20, 30, 45, 60])
                            PopupMenuItem(
                              value: 'sleep_$minutes',
                              child: UiCaption(
                                english
                                    ? 'Sleep timer · $minutes min'
                                    : 'স্লিপ টাইমার · $minutes মিনিট',
                              ),
                            ),
                          if (_sleep?.isActive == true)
                            PopupMenuItem(
                              value: 'sleep',
                              child: UiCaption(
                                english
                                    ? 'Cancel sleep timer'
                                    : 'স্লিপ টাইমার বাতিল',
                              ),
                            ),
                          if (canDownload)
                            PopupMenuItem(
                              value: 'offline',
                              enabled: !_audioDownloading && !_audioLoading,
                              child: UiCaption(
                                _audioDownloading
                                    ? (english
                                        ? 'Downloading…'
                                        : 'নামানো হচ্ছে…')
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
                            child: UiCaption(
                              english ? 'Sources & Copyright' : 'উৎস ও স্বত্ব',
                            ),
                          ),
                        ],
                  ),
                ],
              ),
      body: Column(
        children: [
          if (_focus)
            SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  onPressed: () => setState(() => _focus = false),
                  icon: Icon(Icons.fullscreen_exit, color: ink),
                ),
              ),
            ),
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
                  final useExtra = translationSources.containsKey(_extraLang);
                  final extra = _meanings[chapter]?[verse.number - 1];
                  final englishText = _extraLang != 'bn';
                  final note =
                      useExtra
                          ? extra?.$2 ?? ''
                          : englishText
                          ? (_englishFor(verse).translationNotesEn ?? '')
                          : verse.translationNotes;
                  final brief = buildShortTafsir(note);
                  final summary =
                      englishText ? _englishSummaryFor(verse) : null;
                  final translation =
                      useExtra
                          ? extra?.$1 ??
                              (_translationError
                                  ? _label(
                                    context,
                                    'Offline text unavailable. Update Noori.',
                                  )
                                  : '')
                          : englishText
                          ? (_englishFor(verse).translationEn ??
                              summary ??
                              'English translation unavailable. Update Noori.')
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
                      if (!_focus)
                        CustomPaint(
                          key: ValueKey('quran_reader_hero_$chapter'),
                          painter: _QuietSurahCover(
                            chapter: chapter,
                            dark: dark,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(24, 27, 24, 17),
                            child: Column(
                              children: [
                                UiCaption(
                                  english
                                      ? info.displayName
                                      : info.displayNameBn,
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
                              child: NooriText(
                                verse.arabic,
                                key: const Key('quran_reader_arabic'),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 35 * _readerScale,
                                  height: 1.68,
                                  color: ink,
                                  fontFamily: _arabicFamily,
                                ),
                              ),
                            ),
                            const SizedBox(height: 21),
                            NooriText(
                              translation,
                              key: const Key('quran_reader_translation'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: ink,
                                fontSize: 20 * _readerScale,
                                height: 1.58,
                              ),
                            ),
                            if (!useExtra &&
                                summary != null &&
                                verse.translationEn == null)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: NooriText(
                                  'Concise English meaning',
                                  style: TextStyle(color: muted, fontSize: 12),
                                ),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextButton.icon(
                          key: ValueKey(
                            'quran_source_$chapter-${verse.number}',
                          ),
                          onPressed: () => _sources(context),
                          icon: Icon(
                            Icons.menu_book_outlined,
                            color: accent,
                            size: 17,
                          ),
                          label: NooriText(
                            useExtra
                                ? translationCredit(_extraLang!)
                                : '${_label(context, "Sources")} · QuranEnc\n${englishText ? "English · Saheeh International" : "বাংলা · ড. আবূ বকর মুহাম্মাদ যাকারিয়া"}',
                            style: TextStyle(
                              color: accent,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                      if (!_focus)
                        Center(
                          child: TextButton.icon(
                            onPressed:
                                () => reportN(
                                  context,
                                  'Quran $chapter:${verse.number} · $_extraLang',
                                  publisher:
                                      useExtra
                                          ? translationUrl(_extraLang!, chapter)
                                          : null,
                                ),
                            icon: Icon(
                              Icons.flag_outlined,
                              size: 16,
                              color: muted,
                            ),
                            label: NooriText(
                              reportLabel(context),
                              style: TextStyle(color: muted),
                            ),
                          ),
                        ),
                      if (useExtra && note.trim().isNotEmpty)
                        ExpansionTile(
                          title: NooriText(
                            trN(context, 'টীকা', 'Notes', 'टिप्पणी', 'حواشی'),
                            style: TextStyle(color: ink),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: NooriText(
                                note,
                                style: TextStyle(color: ink),
                              ),
                            ),
                          ],
                        )
                      else if (note.trim().isNotEmpty)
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
                              title: NooriText(
                                _label(context, 'Tafsir & notes'),
                                style: TextStyle(
                                  color: ink,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              subtitle: Builder(
                                builder: (context) {
                                  final tile = ExpansibleController.of(context);
                                  return ListenableBuilder(
                                    listenable: tile,
                                    child: NooriText(
                                      brief.isEmpty
                                          ? _label(context, 'Read full note')
                                          : brief,
                                      style: TextStyle(
                                        height: 1.52,
                                        fontSize: 15 * _readerScale,
                                        color: ink,
                                      ),
                                    ),
                                    builder:
                                        (context, preview) =>
                                            tile.isExpanded
                                                ? const SizedBox.shrink()
                                                : preview!,
                                  );
                                },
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
          if (_focus)
            const SafeArea(top: false, child: SizedBox.shrink())
          else if (compactAudio)
            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(12, 4, 12, 10),
              child: DecoratedBox(
                key: const Key('quran_reader_audio_dock'),
                decoration: BoxDecoration(
                  color: panel,
                  border: Border.all(color: stroke),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  key: const Key('quran_reader_player_bar'),
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(
                      key: const Key('quran_reader_previous'),
                      tooltip: _label(context, 'Previous ayah'),
                      icon: Icon(Icons.skip_previous_rounded, color: ink),
                      onPressed:
                          _currentIndex == 0 || _markingRead
                              ? null
                              : _skipPreviousAyah,
                    ),
                    IconButton.filled(
                      key: const Key('quran_reader_play'),
                      tooltip: _label(
                        context,
                        _playerState == PlayerState.playing ? 'Pause' : 'Play',
                      ),
                      style: IconButton.styleFrom(
                        backgroundColor: accent,
                        foregroundColor: onAccent,
                      ),
                      icon:
                          _audioLoading
                              ? const SizedBox.square(
                                dimension: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                              : Icon(
                                _playerState == PlayerState.playing
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                      onPressed:
                          _audioLoading || _markingRead ? null : _toggleAudio,
                    ),
                    IconButton(
                      key: const Key('quran_reader_next'),
                      tooltip: _label(context, 'Next ayah'),
                      icon: Icon(Icons.skip_next_rounded, color: ink),
                      onPressed:
                          _currentIndex == total - 1 || _markingRead
                              ? null
                              : _skipNextAyah,
                    ),
                    IconButton(
                      key: const Key('quran_reader_mark_read'),
                      tooltip: trN(context, 'আয়াত পড়েছি', 'Mark ayah read'),
                      icon: Icon(
                        chapterComplete
                            ? Icons.check_circle_outline
                            : Icons.bookmark_add_outlined,
                        color: ink,
                      ),
                      onPressed: _markingRead ? null : _markAsRead,
                    ),
                  ],
                ),
              ),
            )
          else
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
                              child: UiCaption(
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
                                  label:
                                      english ? 'Previous ayah' : 'আগের আয়াত',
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
                                          ? (english
                                              ? 'Loading…'
                                              : 'লোড হচ্ছে…')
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
                      label: UiCaption(
                        chapterComplete
                            ? (english ? 'Mark as read' : 'পড়া হয়েছে')
                            : (english ? 'Save progress' : 'পড়েছি'),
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
