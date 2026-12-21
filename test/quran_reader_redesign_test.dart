import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

const _verse1 = ShortSurahVerse(
  number: 1,
  arabic: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
  translation: 'বলুন, তিনি আল্লাহ, এক।',
  translationEn: 'Say: He is Allah, the One.',
  translationNotes: '',
);
const _verse2 = ShortSurahVerse(
  number: 2,
  arabic: 'ٱللَّهُ ٱلصَّمَدُ',
  translation: 'আল্লাহ অমুখাপেক্ষী।',
  translationEn: 'Allah, the Eternal Refuge.',
  translationNotes: '',
);
const _surah = ShortSurah(
  number: 112,
  nameBn: 'আল ইখলাস',
  nameAr: 'الإخلاص',
  ayahCount: 2,
  verses: [_verse1, _verse2],
);

Future<void> _open(
  WidgetTester tester, {
  bool dark = false,
  AudioPlayer? audio,
}) async {
  tester.view.physicalSize = const Size(320, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: Scaffold(
        body: Builder(
          builder:
              (context) => TextButton(
                onPressed:
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder:
                            (_) => ShortSurahDetailScreen(
                              surah: _surah,
                              createAudioPlayer:
                                  audio == null ? null : () => audio,
                            ),
                      ),
                    ),
                child: const Text('Open test Surah'),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open test Surah'));
  await tester.pumpAndSettle();
}

double _size(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key)).first).style!.fontSize!;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'two-finger pinch reflows Arabic and translation without paging',
    (tester) async {
      await _open(tester);
      final region = find.byKey(const Key('quran_reader_zoom_region'));
      final center = tester.getCenter(region);
      final initialArabic = _size(tester, 'quran_reader_arabic');
      final initialTranslation = _size(tester, 'quran_reader_translation');
      final first = await tester.startGesture(center - const Offset(35, 0));
      final second = await tester.startGesture(center + const Offset(35, 0));
      await tester.pump();
      await first.moveBy(const Offset(-25, 0));
      await second.moveBy(const Offset(25, 0));
      await tester.pump();
      expect(_size(tester, 'quran_reader_arabic'), greaterThan(initialArabic));
      expect(
        _size(tester, 'quran_reader_translation'),
        greaterThan(initialTranslation),
      );
      expect(find.text('Ayah 1 / 4'), findsOneWidget);
      expect(
        tester.widget<PageView>(find.byType(PageView)).physics,
        isA<NeverScrollableScrollPhysics>(),
      );
      await first.moveBy(const Offset(30, 0));
      await second.moveBy(const Offset(-30, 0));
      await tester.pump();
      expect(_size(tester, 'quran_reader_arabic'), lessThan(initialArabic));
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(
        tester.widget<PageView>(find.byType(PageView)).physics,
        isA<PageScrollPhysics>(),
      );
      await tester.tap(find.byKey(const Key('quran_reader_zoom_options')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quran_reader_zoom_reset')));
      await tester.pump();
      Navigator.of(
        tester.element(find.byKey(const Key('quran_reader_zoom_reset'))),
      ).pop();
      await tester.pumpAndSettle();
      expect(_size(tester, 'quran_reader_arabic'), initialArabic);
      await tester.drag(region, const Offset(-230, 0));
      await tester.pumpAndSettle();
      expect(find.text('Ayah 2 / 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Confirming the tenth distinct ayah shows the daily streak exactly once',
    (tester) async {
      final day = DateTime.now();
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      SharedPreferences.setMockInitialValues({
        'quran_activity_ayahs_$key': [
          '112:2',
          '112:3',
          '112:4',
          '113:1',
          '113:2',
          '113:3',
          '113:4',
          '113:5',
          '114:1',
        ],
      });
      await _open(tester);
      final initialPrefs = await SharedPreferences.getInstance();
      expect(
        initialPrefs.getStringList('quran_activity_ayahs_$key'),
        hasLength(9),
      );
      expect(
        initialPrefs.getStringList('quran_activity_qualified_days'),
        isNull,
      );
      await tester.tap(find.byKey(const Key('quran_reader_mark_read')));
      for (
        var i = 0;
        i < 8 &&
            find.byKey(const Key('quran_streak_dialog')).evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('quran_activity_qualified_days'),
        contains(key),
      );
      expect(prefs.getString('quran_streak_last_notice_date'), key);
      final popup = find.byKey(const Key('quran_streak_dialog'));
      expect(popup, findsOneWidget);
      await tester.tap(find.byKey(const Key('quran_streak_continue')));
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open test Surah'));
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Labeled reader controls sit above the progress button', (
    tester,
  ) async {
    await _open(tester);
    final progress = find.byKey(const Key('quran_reader_mark_read'));
    final prev = tester.getCenter(
      find.byKey(const Key('quran_reader_previous')),
    );
    final play = tester.getCenter(find.byKey(const Key('quran_reader_play')));
    final next = tester.getCenter(find.byKey(const Key('quran_reader_next')));
    expect(play.dy, lessThan(tester.getTopLeft(progress).dy));
    expect(find.text('Previous ayah'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Next ayah'), findsOneWidget);
    expect(prev.dy, play.dy);
    expect(next.dy, play.dy);
    expect(prev.dx, lessThan(play.dx));
    expect(play.dx, lessThan(next.dx));
  });

  testWidgets('Autoplay follows manual navigation and is restored on reopen', (
    tester,
  ) async {
    final audio = _ReaderAudioFake();
    await _open(tester, audio: audio);
    const switchKey = Key('quran_reader_autoplay');
    final toggle = find.byKey(switchKey);
    expect(tester.widget<Switch>(toggle).value, isFalse);
    await tester.tap(toggle);
    await tester.pumpAndSettle();
    expect(tester.widget<Switch>(toggle).value, isTrue);
    await tester.tap(find.byKey(const Key('quran_reader_next')));
    await tester.pumpAndSettle();
    expect(audio.urls.single, buildAyahAudioUrl(112, 2));
    await tester.tap(find.byKey(const Key('quran_reader_previous')));
    await tester.pumpAndSettle();
    expect(audio.urls.last, buildAyahAudioUrl(112, 1));
    await tester.pageBack();
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('quran_reader_autoplay'), isTrue);
    await _open(tester, audio: _ReaderAudioFake());
    expect(tester.widget<Switch>(toggle).value, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Natural completion advances and stops cleanly at the last ayah',
    (tester) async {
      SharedPreferences.setMockInitialValues({'quran_reader_autoplay': true});
      final audio = _ReaderAudioFake();
      await _open(tester, audio: audio);
      final play = find.byKey(const Key('quran_reader_play'));
      expect(audio.urls, isEmpty);
      await tester.tap(play);
      await tester.pumpAndSettle();
      expect(find.text('Pause'), findsOneWidget);
      expect(audio.urls, [buildAyahAudioUrl(112, 1)]);
      audio.finish();
      await tester.pumpAndSettle();
      expect(find.text('Ayah 2 / 4'), findsOneWidget);
      expect(audio.urls, [
        buildAyahAudioUrl(112, 1),
        buildAyahAudioUrl(112, 2),
      ]);
      audio.finish();
      await tester.pumpAndSettle();
      expect(find.text('Ayah 2 / 4'), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
      expect(audio.urls, hasLength(2));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Pausing and resuming keeps the same ayah audio source', (
    tester,
  ) async {
    final audio = _ReaderAudioFake();
    await _open(tester, audio: audio);
    final control = find.byKey(const Key('quran_reader_play'));
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(audio.state, PlayerState.playing);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(audio.state, PlayerState.paused);
    expect(find.text('Play'), findsOneWidget);
    await tester.tap(control);
    await tester.pumpAndSettle();
    expect(audio.state, PlayerState.playing);
    expect(audio.urls, [buildAyahAudioUrl(112, 1)]);
    await tester.tap(find.byKey(const Key('quran_reader_next')));
    await tester.pumpAndSettle();
    expect(audio.state, PlayerState.stopped);
    expect(find.text('Ayah 2 / 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Turning autoplay off preserves manual Play and never advances', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'quran_reader_autoplay': true});
    final audio = _ReaderAudioFake();
    await _open(tester, audio: audio);
    final play = find.byKey(const Key('quran_reader_play'));
    await tester.tap(play);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('quran_reader_autoplay')));
    await tester.pumpAndSettle();
    audio.finish();
    await tester.pumpAndSettle();
    expect(find.text('Ayah 1 / 4'), findsOneWidget);
    await tester.tap(find.byKey(const Key('quran_reader_next')));
    await tester.pumpAndSettle();
    expect(audio.urls.single, buildAyahAudioUrl(112, 1));
    expect(find.text('Ayah 2 / 4'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Saving a partial Surah never marks it complete', (tester) async {
    SharedPreferences.setMockInitialValues({
      'quran_activity_ayahs': ['112:2', '112:4'],
    });
    await _open(tester);
    final action = find.byKey(const Key('quran_reader_mark_read'));
    expect(find.text('Save progress'), findsOneWidget);
    expect(find.text('Ayahs read'), findsNothing);
    final bar = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('quran_reader_progress')),
    );
    expect(bar.value, .25);
    expect(find.text('Ayah 1 / 4'), findsOneWidget);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byType(ShortSurahDetailScreen), findsOneWidget);
    expect(find.textContaining('Progress saved: 3/4 ayahs'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('noor_quran_read_surahs'), isNull);
    expect(prefs.getString('noor_quran_last_location'), '112:1');
  });

  testWidgets('Mark as read persists and opens the Surah catalog', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'quran_activity_ayahs': ['112:2', '112:3', '112:4'],
    });
    await _open(tester, dark: true);
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const Key('quran_reader_scaffold')),
    );
    expect(scaffold.backgroundColor, const Color(0xFF0D231C));
    expect(find.byKey(const ValueKey('quran_reader_hero_112')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quran_reader_mark_read')));
    await tester.pumpAndSettle();
    expect(find.byType(ShortSurahDetailScreen), findsNothing);
    expect(find.byKey(const Key('quran_tab_surah')), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('noor_quran_read_surahs'), ['112']);
    expect(prefs.getString('noor_quran_last_location'), '112:1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ordinary Back returns without marking the Surah read', (
    tester,
  ) async {
    await _open(tester);
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const Key('quran_reader_scaffold')),
    );
    expect(scaffold.backgroundColor, const Color(0xFFEDE6D8));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open test Surah'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('noor_quran_read_surahs'), isNull);
  });
  testWidgets(
    'narrow split-source reader shows actual ayah and only one heading',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const verse = ShortSurahVerse(
        number: 4,
        arabic: 'إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
        translation: 'অর্থ',
        translationEn: 'Reader fixture',
        translationNotes: '',
        translationNotesEn: '[1] Fixture explanatory note.',
        sourceSurahNumber: 94,
      );
      const division = ShortSurah(
        number: 1,
        nameBn: 'পরীক্ষা',
        nameAr: '',
        ayahCount: 1,
        verses: [verse],
      );
      await tester.pumpWidget(
        MaterialApp(
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(1.8)),
                child: child!,
              ),
          home: const ShortSurahDetailScreen(surah: division),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Ayah 4 / 8'), findsOneWidget);
      expect(find.byKey(const Key('quran_reader_title')), findsOneWidget);
      expect(find.text('50%'), findsNothing);
      final readerScroll = find.descendant(
        of: find.byKey(const ValueKey('quran-reader-94-4-0')),
        matching: find.byType(Scrollable),
      );
      final progress = find.byKey(const Key('quran_reader_progress'));
      await tester.scrollUntilVisible(progress, 85, scrollable: readerScroll);
      final bar = tester.widget<LinearProgressIndicator>(progress);
      expect(bar.value, .5);
      final tafsir = find.byKey(const ValueKey('quran_reader_tafsir_94-4'));
      await tester.scrollUntilVisible(tafsir, 110, scrollable: readerScroll);
      expect(tafsir, findsOneWidget);
      final preview = find.text('Fixture explanatory note.');
      final fullNote = find.descendant(
        of: tafsir,
        matching: find.byType(SelectableText),
      );
      expect(preview, findsOneWidget);
      expect(fullNote, findsNothing);
      final title = find.text('Tafsir & notes');
      await Scrollable.ensureVisible(tester.element(title), alignment: .35);
      await tester.pumpAndSettle();
      await tester.tap(title.hitTestable());
      await tester.pumpAndSettle();
      expect(fullNote, findsOneWidget);
      expect(
        tester.widget<SelectableText>(fullNote).textSpan!.toPlainText(),
        contains('Fixture explanatory note.'),
      );
      expect(
        find.descendant(
          of: tafsir,
          matching: find.byWidgetPredicate(
            (w) => w is Text && w.data == 'Fixture explanatory note.',
          ),
        ),
        findsNothing,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}

class _ReaderAudioFake extends Fake implements AudioPlayer {
  final _states = StreamController<PlayerState>.broadcast();
  final _completed = StreamController<void>.broadcast();
  final urls = <String>[];
  PlayerState _state = PlayerState.stopped;

  @override
  PlayerState get state => _state;

  @override
  Stream<PlayerState> get onPlayerStateChanged => _states.stream;

  @override
  Stream<void> get onPlayerComplete => _completed.stream;

  void _setState(PlayerState value) {
    _state = value;
    _states.add(value);
  }

  void finish() {
    _setState(PlayerState.completed);
    _completed.add(null);
  }

  @override
  Future<void> play(
    Source source, {
    double? volume,
    double? balance,
    AudioContext? ctx,
    Duration? position,
    PlayerMode? mode,
  }) async {
    urls.add((source as UrlSource).url);
    _setState(PlayerState.playing);
  }

  @override
  Future<void> stop() async => _setState(PlayerState.stopped);

  @override
  Future<void> pause() async => _setState(PlayerState.paused);

  @override
  Future<void> resume() async => _setState(PlayerState.playing);

  @override
  Future<void> dispose() async {
    await _states.close();
    await _completed.close();
  }
}
