import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'dart:io';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:islamic_app/app.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/first_run_language.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/features/settings/providers/settings_provider.dart';
import 'package:islamic_app/features/settings/screens/first_run_language_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.azmain.islamic_app/startup');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  testWidgets('startup uses only the native branding', (tester) async {
    expect(File('lib/main.dart').readAsStringSync().split('runApp(').length, 2);
  });

  for (final (language, city, label, activity, direction) in const [
    ('ur', 'pk_multan', 'مزید', 'میری سرگرمی', TextDirection.rtl),
    ('ar', 'sa_makkah', 'المزيد', 'نشاطي', TextDirection.rtl),
    ('hi', 'in_lucknow', 'और', 'मेरी गतिविधि', TextDirection.ltr),
  ]) {
    testWidgets('$language home direction and More dashboard', (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'lang': language,
        'home_city': city,
      });
      final data = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPrefsProvider.overrideWithValue(data)],
          child: const IslamicApp(),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      final more = find.text(label);
      expect(Directionality.of(tester.element(more)), TextDirection.ltr);
      expect(
        tester
            .renderObject<RenderParagraph>(
              find.descendant(of: more, matching: find.byType(RichText)),
            )
            .textDirection,
        direction,
      );
      expect(
        tester.getCenter(find.byKey(const Key('noor-nav-0'))).dx,
        lessThan(tester.getCenter(find.byKey(const Key('noor-nav-4'))).dx),
      );
      await tester.tap(find.byKey(const Key('noor-nav-4')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(const Key('more_scaffold')), findsOneWidget);
      expect(find.text(activity), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  setUp(() async {
    await loadPrayerCountries();
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(channel, null);
  });

  void mockInstall({required bool fresh}) {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'isFreshInstall');
      return fresh;
    });
  }

  Future<SharedPreferences> prefs(Map<String, Object> data) {
    SharedPreferences.setMockInitialValues(data);
    return SharedPreferences.getInstance();
  }

  test(
    'new Android install without preferences shows language picker',
    () async {
      mockInstall(fresh: true);
      expect(await needsFirstRunLanguagePicker(await prefs({})), isTrue);
    },
  );

  test(
    'Interrupted first-run save recovers the selected language and city',
    () async {
      final saved = await prefs({
        'home_city': 'sa_makkah',
        'noor_first_run_pending_setup': <Object>['en', 'sa_makkah'],
      });
      expect(await needsFirstRunLanguagePicker(saved), isFalse);
      expect(saved.getString('lang'), 'en');
      expect(saved.getString('home_city'), 'sa_makkah');
      expect(saved.getStringList('noor_first_run_pending_setup'), isNull);
    },
  );

  test('Interrupted setup restores prayer preferences with the city', () async {
    final data = await prefs({
      'noor_first_run_pending_setup': <Object>[
        'bn',
        'dhaka',
        'BD',
        'muslimWorldLeague',
        'hanbali',
      ],
      'home_hanafi': true,
    });
    expect(await needsFirstRunLanguagePicker(data), isFalse);
    expect(data.getInt('home_calc_method'), 1);
    expect(data.getString('profile_prayer_madhhab'), 'hanbali');
    expect(data.containsKey('home_hanafi'), isFalse);
    expect(data.getString('home_city'), 'dhaka');
  });
  test('Android update with no prefs skips language picker', () async {
    mockInstall(fresh: false);
    expect(await needsFirstRunLanguagePicker(await prefs({})), isFalse);
  });

  test('restored preferences keep defaults and skip language picker', () async {
    mockInstall(fresh: true);
    final data = await prefs({'noor_first_open_at': 123, 'theme': 1});
    expect(await needsFirstRunLanguagePicker(data), isFalse);
    expect(data.getInt('theme'), 1);
    expect(data.containsKey('lang'), isFalse);
  });

  test('unavailable native check never blocks startup', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'UNAVAILABLE'),
    );
    expect(await needsFirstRunLanguagePicker(await prefs({})), isFalse);
  });

  for (final language in ['bn', 'en', 'ur', 'hi', 'ar']) {
    test('saved $language skips first-run selection on relaunch', () async {
      mockInstall(fresh: true);
      final saved = await prefs({'lang': language});
      expect(await needsFirstRunLanguagePicker(saved), isFalse);
    });
    testWidgets('$language opens home and remains selected on next launch', (
      tester,
    ) async {
      final data = await prefs({});
      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPrefsProvider.overrideWithValue(data)],
          child: const MaterialApp(
            home: FirstRunLanguageGate(enabled: true, child: _HomeProbe()),
          ),
        ),
      );
      expect(find.text('Choose your language'), findsOneWidget);
      expect(find.textContaining('actual-home-'), findsNothing);
      final target = find.byKey(Key('first_run_$language'));
      await tester.ensureVisible(target);
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(data.getString('lang'), isNull);
      if (language == 'ur') {
        expect(find.text('ملک منتخب کریں'), findsOneWidget);
        await tester.tap(find.byKey(const Key('prayer_country_PK')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('prayer_location_search')),
          'ملتان',
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('prayer_city_pk_multan')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('prayer_location_confirm')));
        await tester.pumpAndSettle();
      } else if (language == 'en') {
        final search = find.byKey(const Key('prayer_location_search'));
        await tester.enterText(search, 'Saudi');
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('prayer_country_SA')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('prayer_city_sa_makkah')), findsOneWidget);
        expect(find.byKey(const Key('prayer_city_sa_madinah')), findsOneWidget);
        expect(
          tester
              .widget<FilledButton>(
                find.byKey(const Key('prayer_location_confirm')),
              )
              .onPressed,
          isNull,
        );
        await tester.tap(find.byKey(const Key('prayer_city_sa_makkah')));
        await tester.pumpAndSettle();
        expect(
          find.text('Prayer times will use local time in Makkah.'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('prayer_location_confirm')));
        await tester.pumpAndSettle();
      } else {
        await _finishLocation(tester);
      }
      expect(data.getString('home_city'), isNull);
      expect(data.getString('lang'), isNull);
      for (final key in ['hanafi', 'shafii', 'maliki', 'hanbali']) {
        expect(find.byKey(Key('setup_school_$key')), findsOneWidget);
      }
      if (language == 'en') {
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(data.getString('home_city'), isNull);
        await tester.tap(find.byKey(const Key('prayer_location_confirm')));
        await tester.pumpAndSettle();
        expect(find.text('Umm al-Qura'), findsWidgets);
        await tester.tap(find.byKey(const Key('setup_method')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Muslim World League').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('setup_school_maliki')));
        await tester.pumpAndSettle();
      }
      await _finishPrayer(tester);
      if (language == 'en') {
        expect(data.getString('profile_prayer_madhhab'), 'maliki');
        expect(data.getInt('home_calc_method_SA'), 1);
      } else {
        expect(data.getString('profile_prayer_madhhab'), 'hanafi');
        expect(
          data.getInt(
            language == 'ur' ? 'home_calc_method_PK' : 'home_calc_method',
          ),
          0,
        );
      }
      expect(
        data.getString('home_city'),
        language == 'ur'
            ? 'pk_multan'
            : language == 'en'
            ? 'sa_makkah'
            : 'dhaka',
      );
      expect(find.text('actual-home-$language'), findsOneWidget);
      expect(find.text('Choose your language'), findsNothing);
      expect(data.getString('lang'), language);

      final newLaunch = ProviderContainer(
        overrides: [sharedPrefsProvider.overrideWithValue(data)],
      );
      addTearDown(newLaunch.dispose);
      expect(newLaunch.read(settingsProvider).lang, language);
    });
  }

  testWidgets('small and large-text phone can reach both cards', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final data = await prefs({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(data)],
        child: MaterialApp(
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.4)),
                child: child!,
              ),
          home: const FirstRunLanguageGate(enabled: true, child: _HomeProbe()),
        ),
      ),
    );
    final choice = find.byKey(const Key('first_run_en'));
    await tester.ensureVisible(choice);
    expect(tester.takeException(), isNull);
    await tester.tap(choice);
    await tester.pumpAndSettle();
    await _finishLocation(tester);
    await _finishPrayer(tester);
    expect(find.text('actual-home-en'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _HomeProbe extends ConsumerWidget {
  const _HomeProbe();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text('actual-home-${ref.watch(settingsProvider).lang}');
  }
}

Future<void> _finishLocation(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('prayer_country_BD')));
  await tester.pumpAndSettle();
  final dhaka = find.byKey(const Key('prayer_city_dhaka'));
  await tester.ensureVisible(dhaka);
  await tester.tap(dhaka);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(const Key('prayer_location_confirm')));
  await tester.pumpAndSettle();
}

Future<void> _finishPrayer(WidgetTester tester) async {
  final confirm = find.byKey(const Key('setup_prayer_confirm'));
  await tester.ensureVisible(confirm);
  await tester.tap(confirm);
  await tester.pumpAndSettle();
}
