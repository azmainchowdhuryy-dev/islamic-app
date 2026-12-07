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
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.azmain.islamic_app/startup');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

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

  for (final language in ['bn', 'en']) {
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
