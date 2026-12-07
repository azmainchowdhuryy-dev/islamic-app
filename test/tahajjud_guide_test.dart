import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/home/screens/tahajjud_guide_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  for (final bengali in [true, false]) {
    testWidgets(
      'Tahajjud guide is readable at large text in ${bengali ? 'Bangla' : 'English'}',
      (tester) async {
        tester.view.physicalSize = const Size(320, 670);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            builder:
                (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.7)),
                  child: child!,
                ),
            home: TahajjudGuideScreen(
              bengali: bengali,
              city: bengali ? 'টাঙ্গাইল' : 'Tangail',
              isha: '7:30 PM',
              lastThird: '1:55 AM',
              fajr: '5:20 AM',
            ),
          ),
        );
        expect(find.text('1:55 AM'), findsOneWidget);
        for (final label
            in bengali
                ? [
                  'সহিহ বুখারি ১১৪৫',
                  'আল-ইসরা ১৭:৭৯',
                  'সহিহ মুসলিম ১১৬৩a',
                  'সহিহ মুসলিম ৭৬৮',
                  'সহিহ বুখারি ৯৯০',
                  'আল-বাকারা ২:২০১',
                ]
                : [
                  'Sahih al-Bukhari 1145',
                  'Al-Isra 17:79',
                  'Sahih Muslim 1163a',
                  'Sahih Muslim 768',
                  'Sahih al-Bukhari 990',
                  'Al-Baqarah 2:201',
                ]) {
          await tester.scrollUntilVisible(
            find.widgetWithText(TextButton, label),
            175,
          );
          expect(find.widgetWithText(TextButton, label), findsOneWidget);
          expect(tester.takeException(), isNull);
        }
        expect(find.byType(SelectableText), findsOneWidget);
      },
    );
  }
}
