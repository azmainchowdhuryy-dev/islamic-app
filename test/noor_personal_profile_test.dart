import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/hadith/models/hadith.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/hadith/screens/hadith_dua_screen.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/models/prayer_location_preferences.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:islamic_app/features/settings/models/noor_personal_profile.dart';
import 'package:islamic_app/shared/widgets/main_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const dhaka = HomeCity(
  id: 'dhaka',
  nameBn: 'ঢাকা',
  nameEn: 'Dhaka',
  lat: 23.81,
  lng: 90.41,
);
const dubai = HomeCity(
  id: 'ae-dubai',
  nameBn: 'দুবাই',
  nameEn: 'Dubai',
  countryCode: 'AE',
  timeZone: 'Asia/Dubai',
  lat: 25.20,
  lng: 55.27,
);
const makkah = HomeCity(
  id: 'sa-makkah',
  nameBn: 'মক্কা',
  nameEn: 'Makkah',
  countryCode: 'SA',
  timeZone: 'Asia/Riyadh',
  lat: 21.42,
  lng: 39.82,
);

Future<SharedPreferences> setup(
  WidgetTester tester,
  Map<String, Object> initial,
) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        appClockProvider.overrideWithValue(() => DateTime.utc(2026, 12, 8, 8)),
        prayerCountriesProvider.overrideWith(
          (ref) async => const [
            PrayerCountry('BD', 'বাংলাদেশ', 'Bangladesh', [dhaka]),
            PrayerCountry('AE', 'সংযুক্ত আরব আমিরাত', 'UAE', [dubai]),
            PrayerCountry('SA', 'সৌদি আরব', 'Saudi Arabia', [makkah]),
          ],
        ),
        hadithListProvider.overrideWith((ref) => <Hadith>[]),
        verifiedDuasProvider.overrideWith((ref) => <Map<String, dynamic>>[]),
      ],
      child: const MaterialApp(home: MainShell()),
    ),
  );
  await wait(tester);
  return prefs;
}

Future<void> wait(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 450));
  await tester.pump();
}

Future<void> tapKey(
  WidgetTester tester,
  String key, {
  bool scroll = false,
}) async {
  final target = find.byKey(Key(key));
  if (scroll) {
    final scrollable =
        find
            .descendant(
              of: find.byKey(const Key('personal_profile_scroll')),
              matching: find.byType(Scrollable),
            )
            .first;
    await tester.scrollUntilVisible(target, 140, scrollable: scrollable);
    await Scrollable.ensureVisible(tester.element(target), alignment: .4);
    await tester.pump();
  }
  expect(target.hitTestable(), findsOneWidget);
  await tester.tap(target);
  await wait(tester);
}

Future<void> goTab(WidgetTester tester, String name) async {
  await tester.tap(
    find.descendant(
      of: find.byKey(const Key('noor-five-tab-bar')),
      matching: find.text(name),
    ),
  );
  await wait(tester);
}

Future<void> chooseCity(
  WidgetTester tester,
  String country,
  HomeCity city,
) async {
  await tapKey(tester, 'prayer_country_$country');
  await tapKey(tester, 'prayer_city_${city.id}');
  await tapKey(tester, 'prayer_location_confirm');
}

class TestGoogleUser implements User {
  @override
  String? get displayName => 'Fallback Name';

  @override
  List<UserInfo> get providerData => [TestGoogleInfo()];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class TestGoogleInfo implements UserInfo {
  @override
  String get providerId => 'google.com';

  @override
  String? get displayName => '  Google Profile Name  ';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  test('Account label prefers the Google display name over the fallback', () {
    expect(noorAccountName(TestGoogleUser()), 'Google Profile Name');
    expect(noorAccountName(null), isNull);
  });

  test(
    'Existing Asr and calculation preferences remain effective until changed',
    () async {
      SharedPreferences.setMockInitialValues({
        'home_hanafi': false,
        'home_calc_method': PrayerCalculation.egyptian.index,
      });
      final prefs = await SharedPreferences.getInstance();
      expect(prayerSettingsFor(prefs, dhaka), (
        method: PrayerCalculation.egyptian,
        hanafi: false,
      ));
      await prefs.setString(noorMadhhabPreference, NoorMadhhab.hanafi.name);
      expect(prayerSettingsFor(prefs, dubai), (
        method: PrayerCalculation.dubai,
        hanafi: true,
      ));
      expect(prayerSettingsFor(prefs, dhaka).hanafi, isFalse);
    },
  );

  testWidgets(
    'Profile saves local details and applies city, Asr and method to Home',
    (tester) async {
      final prefs = await setup(tester, {});
      await goTab(tester, 'আরও');
      await tapKey(tester, 'more_personal_profile');
      await tester.enterText(
        find.byKey(const Key('personal_profile_name')),
        'Noor Example',
      );
      await tester.enterText(
        find.byKey(const Key('personal_profile_phone')),
        '+8801700000000',
      );
      await tester.enterText(
        find.byKey(const Key('personal_profile_email')),
        'demo@example.com',
      );
      FocusManager.instance.primaryFocus?.unfocus();
      await wait(tester);
      await tapKey(tester, 'personal_profile_location', scroll: true);
      await chooseCity(tester, 'AE', dubai);
      await tapKey(tester, 'personal_profile_madhhab', scroll: true);
      await tester.tap(find.text('হানাফি').last);
      await wait(tester);
      await tapKey(tester, 'personal_profile_method', scroll: true);
      await tester.tap(find.text('উম্মুল কুরা').last);
      await wait(tester);
      await tapKey(tester, 'personal_profile_save', scroll: true);

      expect(NoorPersonalProfile.read(prefs).email, 'demo@example.com');
      expect(NoorPersonalProfile.read(prefs).phone, '+8801700000000');
      expect(prefs.getString('home_city'), dubai.id);
      expect(prayerSettingsFor(prefs, dubai), (
        method: PrayerCalculation.ummAlQura,
        hanafi: true,
      ));
      await wait(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('more_personal_profile')),
          matching: find.text('Noor Example'),
        ),
        findsOneWidget,
      );
      await goTab(tester, 'হোম');
      expect(
        tester.widget<Text>(find.byKey(const Key('home_location_name'))).data,
        'দুবাই',
      );
      final method = find.byWidgetPredicate(
        (w) => w is PopupMenuButton<PrayerCalculation>,
      );
      await Scrollable.ensureVisible(tester.element(method), alignment: .5);
      await tester.pump();
      expect(
        tester.widget<PopupMenuButton<PrayerCalculation>>(method).initialValue,
        PrayerCalculation.ummAlQura,
      );
      await goTab(tester, 'আরও');
      await tapKey(tester, 'more_personal_profile');
      await tapKey(tester, 'personal_profile_method', scroll: true);
      await tester.tap(find.text('দেশ অনুযায়ী ডিফল্ট').last);
      await wait(tester);
      await tapKey(tester, 'personal_profile_save', scroll: true);
      await wait(tester);
      await goTab(tester, 'হোম');
      expect(prefs.getString('home_city'), dubai.id);
      expect(
        tester.widget<PopupMenuButton<PrayerCalculation>>(method).initialValue,
        PrayerCalculation.dubai,
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Home location saves only with confirmation and appears in profile',
    (tester) async {
      final prefs = await setup(tester, {'home_city': dhaka.id});
      for (final accept in [false, true]) {
        await tapKey(tester, 'home_location_dropdown');
        await chooseCity(tester, 'SA', makkah);
        expect(
          find.byKey(const Key('home_confirm_profile_location')),
          findsOneWidget,
        );
        expect(prefs.getString('home_city'), dhaka.id);
        await tapKey(
          tester,
          accept
              ? 'home_save_profile_location'
              : 'home_cancel_profile_location',
        );
        expect(prefs.getString('home_city'), accept ? makkah.id : dhaka.id);
        expect(
          tester.widget<Text>(find.byKey(const Key('home_location_name'))).data,
          accept ? 'মক্কা' : 'ঢাকা',
        );
      }
      await goTab(tester, 'আরও');
      await tapKey(tester, 'more_personal_profile');
      final locationTile = find.byKey(const Key('personal_profile_location'));
      await Scrollable.ensureVisible(
        tester.element(locationTile),
        alignment: .4,
      );
      await tester.pump();
      expect(
        find.descendant(
          of: locationTile,
          matching: find.text('সৌদি আরব · মক্কা'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
