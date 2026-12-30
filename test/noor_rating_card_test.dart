import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/theme/app_theme.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/hadith/models/hadith.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/shared/widgets/main_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('plugins.flutter.io/url_launcher');
const _market = 'market://details?id=com.azmain.islamic_app';
const _web =
    'https://play.google.com/store/apps/details?id=com.azmain.islamic_app';

Future<void> _mount(WidgetTester tester, {bool bengali = true}) async {
  tester.view.physicalSize = const Size(400, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  SharedPreferences.setMockInitialValues({'lang': bengali ? 'bn' : 'en'});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        appClockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 8, 8)),
        homeCitiesProvider.overrideWith(
          (_) => const [
            HomeCity(
              id: 'dhaka',
              nameBn: 'ঢাকা',
              nameEn: 'Dhaka',
              lat: 23.8103,
              lng: 90.4125,
            ),
          ],
        ),
        hadithListProvider.overrideWith((_) => <Hadith>[]),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: ThemeMode.light,
        home: const MainShell(),
      ),
    ),
  );
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

List<String> _mockLaunches(
  WidgetTester tester,
  bool Function(String url) result,
) {
  final calls = <String>[];
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    expect(call.method, 'launch');
    expect(call.arguments['useWebView'], false);
    expect(call.arguments['useSafariVC'], false);
    final url = call.arguments['url'] as String;
    calls.add(url);
    return result(url);
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  return calls;
}

Future<void> _seek(WidgetTester tester, Finder card, String scrollKey) async {
  final scroll =
      find
          .descendant(
            of: find.byKey(Key(scrollKey)),
            matching: find.byType(Scrollable),
          )
          .first;
  await tester.scrollUntilVisible(card, 280, scrollable: scroll);
  await Scrollable.ensureVisible(tester.element(card), alignment: .6);
  await tester.pump();
}

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  testWidgets('Home rating card opens Noori directly in the Play Store', (
    tester,
  ) async {
    final calls = _mockLaunches(tester, (_) => true);
    await _mount(tester);
    final card = find.byKey(const Key('home_rate_noor'));
    await _seek(tester, card, 'home_main_scroll_view');
    expect(find.text('নূরীকে রেটিং দিন'), findsOneWidget);
    await tester.tap(card);
    await tester.pump();
    expect(calls, [_market]);
  });

  testWidgets('More app settings uses the HTTPS listing as a fallback', (
    tester,
  ) async {
    final calls = _mockLaunches(tester, (url) => url == _web);
    await _mount(tester, bengali: false);
    await tester.tap(find.byKey(const Key('noor-nav-4')));
    await tester.pump();
    final tile = find.byKey(const Key('more_settings'));
    await _seek(tester, tile, 'more_scroll');
    await tester.tap(tile);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final card = find.byKey(const Key('settings_rate_noor'));
    await _seek(tester, card, 'more_utility_settings');
    expect(find.text('Rate Noori'), findsOneWidget);
    await tester.tap(card);
    await tester.pump();
    expect(calls, [_market, _web]);
  });
}
