import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/quran/widgets/quran_streak_dialog.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _show(
  WidgetTester tester, {
  required int streak,
  required bool milestone,
  bool bengali = true,
  double textScale = 1,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
      home: Scaffold(
        body: Builder(
          builder:
              (context) => TextButton(
                onPressed:
                    () => showDialog<void>(
                      context: context,
                      builder:
                          (_) => QuranStreakDialog(
                            streak: streak,
                            isMilestone: milestone,
                            bengali: bengali,
                          ),
                    ),
                child: const Text('Show'),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Show'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('first day and later ordinary days confirm the daily goal', (
    tester,
  ) async {
    await _show(tester, streak: 1, milestone: false);
    expect(find.text('তোমার স্ট্রিক শুরু হলো!'), findsOneWidget);
    expect(find.text('১ দিন'), findsOneWidget);
    expect(find.text('আজ ১০টি আলাদা আয়াত পড়া হয়েছে।'), findsOneWidget);
    expect(find.textContaining('মাইলস্টোন'), findsNothing);
    await tester.tap(find.byKey(const Key('quran_streak_continue')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quran_streak_dialog')), findsNothing);

    await _show(tester, streak: 150, milestone: false, bengali: false);
    expect(find.text('Today counts toward your streak!'), findsOneWidget);
    expect(find.text('150 days'), findsOneWidget);
    expect(find.text('You read 10 distinct ayahs today.'), findsOneWidget);
    expect(find.textContaining('MILESTONE'), findsNothing);
  });

  testWidgets('eight milestones have unique icons, accents, and copy', (
    tester,
  ) async {
    final icons = <IconData?>{};
    final accents = <Color?>{};
    final durations = <String?>{};
    const thresholds = [7, 30, 50, 100, 150, 200, 300, 365];
    const titles = [
      'A beautiful first week',
      'Thirty days of reading',
      'Fifty days in a row',
      'A hundred days with the Quran',
      'A 150-day milestone',
      'Two hundred days strong',
      'Three hundred days of practice',
      'A year with the Quran',
    ];
    for (var index = 0; index < thresholds.length; index++) {
      await _show(
        tester,
        streak: thresholds[index],
        milestone: true,
        bengali: false,
      );
      final badge = tester.widget<Icon>(
        find.byKey(const Key('quran_streak_badge')),
      );
      final duration = tester.widget<Text>(
        find.byKey(const Key('quran_streak_duration')),
      );
      expect(find.text(titles[index]), findsOneWidget);
      expect(find.text('You read 10 distinct ayahs today.'), findsOneWidget);
      expect(icons.add(badge.icon), isTrue);
      expect(accents.add(badge.color), isTrue);
      expect(durations.add(duration.data), isTrue);
      expect(
        duration.data,
        index == 7 ? '1 year' : '${thresholds[index]} days',
      );
      await tester.tap(find.byKey(const Key('quran_streak_continue')));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('one-year Bangla card is scrollable at large type', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = const Size(320, 500);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    await _show(tester, streak: 365, milestone: true, textScale: 1.8);
    expect(find.text('১ বছর'), findsOneWidget);
    expect(find.text('কুরআনের সঙ্গে এক বছর'), findsOneWidget);
    final continueButton = find.byKey(const Key('quran_streak_continue'));
    await tester.ensureVisible(continueButton);
    expect(tester.takeException(), isNull);
    await tester.tap(continueButton);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('quran_streak_dialog')), findsNothing);
  });
}
