import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/features/settings/screens/more_screen.dart';
import 'package:islamic_app/features/settings/screens/logo_preview_screen.dart';
import 'package:islamic_app/features/auth/screens/account_screen.dart';
import 'package:islamic_app/shared/widgets/islamic_logo_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('More screen uses the approved app logo and keeps settings',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: const MaterialApp(home: MoreScreen()),
    ));
    await tester.pumpAndSettle();

    final accountLogo = find.descendant(
      of: find.byKey(const Key('more_logo_preview')),
      matching: find.byType(IslamicAppLogo),
    );
    expect(accountLogo, findsOneWidget);
    final logoImage = tester.widget<Image>(
      find.descendant(
        of: accountLogo,
        matching: find.byType(Image),
      ),
    );
    expect(logoImage.image, isA<AssetImage>());
    expect(
      (logoImage.image as AssetImage).assetName,
      'assets/images/noor_mosque_roundel.webp',
    );

    await tester.tap(find.byKey(const Key('more_logo_preview')));
    await tester.pumpAndSettle();

    expect(find.byType(LogoPreviewScreen), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
      Colors.white,
    );
    expect(
      find.descendant(
        of: find.byType(LogoPreviewScreen),
        matching: find.byType(Image),
      ),
      findsNWidgets(1),
    );

    Navigator.of(tester.element(find.byType(LogoPreviewScreen))).pop();
    await tester.pumpAndSettle();

    expect(find.text('আরও'), findsNothing);
    expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNull);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    expect(find.byKey(const Key('more_ramadan_corner')), findsOneWidget);
    expect(find.text('Google দিয়ে লগইন'), findsOneWidget);

    // Account and logo occupy one top panel; real progress comes next.
    final logoY = tester.getTopLeft(find.byKey(const Key('more_logo_preview'))).dy;
    final loginY = tester.getTopLeft(find.byKey(const Key('more_login'))).dy;
    final dashboardY = tester.getTopLeft(find.byKey(const Key('more_progress_dashboard'))).dy;
    expect((loginY - logoY).abs(), lessThan(75));
    expect(dashboardY, greaterThan(loginY));
    expect(find.byKey(const Key('today_quran_reading_card')), findsOneWidget);
    expect(find.byKey(const Key('saved_bookmarks_entry')), findsOneWidget);
    expect(find.text('Noor Pro'), findsNothing);

    await tester.tap(find.byKey(const Key('more_login')));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.textContaining('Firebase সেটআপ সম্পন্ন করতে হবে'), findsOneWidget);
    expect(find.byKey(const Key('account_google_sign_in')), findsOneWidget);
    expect(find.text('Google দিয়ে চালিয়ে যান'), findsOneWidget);
    Navigator.of(tester.element(find.byType(AccountScreen))).pop();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('ভাষা'), 120,
      scrollable: find.byType(Scrollable).first);
    expect(find.text('ভাষা'), findsOneWidget);
    expect(find.text('থিম'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('ফন্টের আকার'), 100,
      scrollable: find.byType(Scrollable).first);
    expect(find.text('ফন্টের আকার'), findsOneWidget);
    expect(find.text('ইবাদত ও আল্লাহর ৯৯ নাম'), findsNothing);
    expect(find.text('নামাজ ট্র্যাকার, দৈনিক আমল ও প্রিয় নাম'), findsNothing);
    expect(find.text('দৈনিক আমল'), findsNothing);
    expect(find.text('আল্লাহর ৯৯ নাম'), findsNothing);

    await tester.scrollUntilVisible(find.text('প্রাইভেসি পলিসি'), 120,
      scrollable: find.byType(Scrollable).first);
    expect(find.byKey(const Key('more_privacy_policy')), findsOneWidget);
    expect(find.byKey(const Key('more_account_deletion')), findsOneWidget);
  });
}
