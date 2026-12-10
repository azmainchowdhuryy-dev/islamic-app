import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/theme/app_theme.dart';
import 'package:islamic_app/features/hadith/models/hadith.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/hadith/screens/hadith_dua_screen.dart';
import 'package:islamic_app/features/settings/screens/ibadah_tools_screen.dart';
import 'package:islamic_app/features/settings/screens/more_screen.dart';
import 'package:islamic_app/features/tools/screens/features_screen.dart';
import 'package:islamic_app/shared/widgets/noor_emerald_style.dart'
    show noorEmerald;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/features/sins_guide/sins_content.dart';
import 'package:islamic_app/features/sins_guide/sins_guide_screen.dart';

Future<void> _openFeature(WidgetTester tester, String label) async {
  final target = find.text(label);
  await Scrollable.ensureVisible(tester.element(target), alignment: .4);
  await tester.pump();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpFeatures(
    WidgetTester tester, {
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1,
    Widget home = const FeaturesScreen(),
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          hadithListProvider.overrideWith((ref) => <Hadith>[]),
          verifiedDuasProvider.overrideWith((ref) => <Map<String, dynamic>>[]),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: themeMode,
          themeAnimationDuration: Duration.zero,
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
          home: home,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('Feature accents and artwork stay legible across themes', (
    tester,
  ) async {
    tester.binding.platformDispatcher.platformBrightnessTestValue =
        Brightness.light;
    addTearDown(
      tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
    );

    for (final mode in [ThemeMode.light, ThemeMode.system, ThemeMode.dark]) {
      await pumpFeatures(tester, themeMode: mode);
      final dark = mode == ThemeMode.dark;
      final icon = tester.widget<Icon>(find.byIcon(Icons.mosque_outlined));
      expect(
        icon.color,
        dark ? const Color(0xFFFFDA81) : const Color(0xFF795112),
      );
      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(
        appBar.backgroundColor,
        dark ? noorEmerald : const Color(0xFFEAF4ED),
      );
      final banner = find.byKey(const Key('features_highlight_banner'));
      expect(
        find.descendant(of: banner, matching: find.text('৮টি ফিচার')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: banner, matching: find.text('৩টি বিভাগ')),
        findsOneWidget,
      );
      final title = tester.widget<Text>(
        find.descendant(of: banner, matching: find.text('ইবাদতের সঙ্গী')),
      );
      expect(title.style?.color, const Color(0xFFFFDA81));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('More opens the dashboard and its back button returns to More', (
    tester,
  ) async {
    await pumpFeatures(tester, home: const MoreScreen());
    final moreScroll = find.byKey(const Key('more_scroll'));
    await tester.scrollUntilVisible(
      find.text('সব ফিচার'),
      120,
      scrollable:
          find
              .descendant(of: moreScroll, matching: find.byType(Scrollable))
              .first,
    );
    await tester.pump();
    await _openFeature(tester, 'সব ফিচার');
    expect(find.byKey(const Key('all_features_dashboard')), findsOneWidget);
    await tester.tap(find.byKey(const Key('all_features_back')));
    await tester.pumpAndSettle();
    expect(moreScroll, findsOneWidget);
    expect(find.byType(FeaturesScreen), findsNothing);
  });

  test('Each sins topic has bilingual content and source links', () {
    expect(sinFolders.map((f) => f.id).toSet(), hasLength(6));
    final entries = sinFolders.expand((folder) => folder.topics);
    expect(entries, hasLength(18));
    for (final (bn, en, bodyBn, bodyEn, sources) in entries) {
      expect([bn, en, bodyBn, bodyEn].every((s) => s.isNotEmpty), isTrue);
      expect(sources, isNotEmpty);
      for (final (label, url) in sources) {
        expect(label.split(' / '), hasLength(2));
        final uri = Uri.parse(url);
        expect(uri.scheme, 'https');
        expect(uri.host, isIn(['quran.com', 'sunnah.com']));
      }
    }
  });

  testWidgets(
    'All Features opens all six sins folders and Back returns in order',
    (tester) async {
      tester.view.physicalSize = const Size(320, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await pumpFeatures(tester, home: const MoreScreen(), textScale: 1.5);
      await tester.scrollUntilVisible(
        find.text('সব ফিচার'),
        130,
        scrollable: find.byType(Scrollable).first,
      );
      await _openFeature(tester, 'সব ফিচার');
      await tester.scrollUntilVisible(
        find.text('গুনাহসমূহ'),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await _openFeature(tester, 'গুনাহসমূহ');
      final dashboard = find.byKey(const Key('sins_guide_dashboard'));
      final list = find.byKey(const Key('sins_guide_scroll'));
      expect(dashboard, findsOneWidget);

      for (final folder in sinFolders) {
        final entry = find.byKey(Key('sins_folder_${folder.id}'));
        final scroller =
            find.descendant(of: list, matching: find.byType(Scrollable)).first;
        await tester.scrollUntilVisible(entry, 130, scrollable: scroller);
        await Scrollable.ensureVisible(tester.element(entry), alignment: .35);
        await tester.pump();
        await tester.tap(entry);
        await tester.pumpAndSettle();
        expect(find.byKey(Key('sins_detail_${folder.id}')), findsOneWidget);
        expect(find.text(folder.topics.first.$1), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(dashboard, findsOneWidget);
      }
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('all_features_dashboard')), findsOneWidget);
    },
  );

  testWidgets('English sins guide displays localized heading and sources', (
    tester,
  ) async {
    await pumpFeatures(
      tester,
      themeMode: ThemeMode.dark,
      home: const SinsGuideScreen(bengali: false),
    );
    expect(find.text('Topic folders'), findsOneWidget);
    await _openFeature(tester, 'Shirk and tawhid');
    expect(find.text('What is major shirk?'), findsOneWidget);
    expect(find.text('Quran 31:13'), findsOneWidget);
  });

  testWidgets('All eight tools fit on narrow phones with larger text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 660);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpFeatures(tester, textScale: 1.8);
    for (final title in [
      'আজকের নামাজ',
      'দৈনিক আমল',
      'রুকইয়াহ',
      'আল্লাহর ৯৯ নাম',
      'তাসবিহ',
      'আল-কুরআন',
      'হাদিস ও দোয়া',
      'গুনাহসমূহ',
    ]) {
      await tester.scrollUntilVisible(
        find.text(title),
        130,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump();
      expect(find.text(title), findsOneWidget);
      expect(tester.getRect(find.text(title)).left, greaterThanOrEqualTo(0));
      expect(tester.getRect(find.text(title)).right, lessThanOrEqualTo(320));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Features screen exposes the remaining supported tools', (
    tester,
  ) async {
    await pumpFeatures(tester);

    expect(find.text('সব ফিচার'), findsOneWidget);
    expect(find.text('আজকের নামাজ'), findsOneWidget);
    expect(find.text('দৈনিক আমল'), findsOneWidget);
    expect(find.text('কিবলা'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('রুকইয়াহ'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('রুকইয়াহ'), findsOneWidget);
    expect(find.text('কিবলা'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('তাসবিহ'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('তাসবিহ'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('হাদিস ও দোয়া'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    expect(find.text('হাদিস ও দোয়া'), findsOneWidget);
  });

  testWidgets('Prayer tracker feature opens only the prayer checklist', (
    tester,
  ) async {
    await pumpFeatures(tester);
    await _openFeature(tester, 'আজকের নামাজ');

    final trackerScreen = find.byType(IbadahToolsScreen);
    expect(trackerScreen, findsOneWidget);
    expect(
      find.descendant(
        of: trackerScreen,
        matching: find.text('ইবাদত ট্র্যাকার'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: trackerScreen,
        matching: find.text('পাঁচ ওয়াক্ত নামাজের হিসাব'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: trackerScreen,
        matching: find.text('আজকের আমলের তালিকা'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: trackerScreen,
        matching: find.text('আল্লাহর সুন্দর নামসমূহ'),
      ),
      findsNothing,
    );
  });

  testWidgets('Daily Amal feature opens only its checklist', (tester) async {
    await pumpFeatures(tester);
    await _openFeature(tester, 'দৈনিক আমল');

    final amalScreen = find.byType(IbadahToolsScreen);
    expect(amalScreen, findsOneWidget);
    expect(
      find.descendant(of: amalScreen, matching: find.text('দৈনিক আমল')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: amalScreen,
        matching: find.text('আজকের আমলের তালিকা'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: amalScreen,
        matching: find.text('পাঁচ ওয়াক্ত নামাজের হিসাব'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: amalScreen,
        matching: find.text('আল্লাহর সুন্দর নামসমূহ'),
      ),
      findsNothing,
    );
  });

  testWidgets('Allah names feature opens only the 99 names list', (
    tester,
  ) async {
    await pumpFeatures(tester);
    await tester.scrollUntilVisible(
      find.text('আল্লাহর ৯৯ নাম'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await _openFeature(tester, 'আল্লাহর ৯৯ নাম');

    final namesScreen = find.byType(IbadahToolsScreen);
    expect(namesScreen, findsOneWidget);
    expect(
      find.descendant(
        of: namesScreen,
        matching: find.text('আল্লাহর সুন্দর নামসমূহ'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: namesScreen,
        matching: find.text('পাঁচ ওয়াক্ত নামাজের হিসাব'),
      ),
      findsNothing,
    );
    expect(
      find.descendant(of: namesScreen, matching: find.text('দৈনিক আমল')),
      findsNothing,
    );
  });

  testWidgets('Hadith and Dua feature opens the combined library', (
    tester,
  ) async {
    await pumpFeatures(tester);
    await tester.scrollUntilVisible(
      find.text('হাদিস ও দোয়া'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await _openFeature(tester, 'হাদিস ও দোয়া');

    final libraryScreen = find.byType(HadithDuaScreen);
    expect(libraryScreen, findsOneWidget);
    expect(
      find.descendant(
        of: libraryScreen,
        matching: find.text('হাদিসের বিষয়সমূহ'),
      ),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('noor_dua_tab')));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: libraryScreen, matching: find.text('দোয়ার বিষয়সমূহ')),
      findsOneWidget,
    );
  });
}
