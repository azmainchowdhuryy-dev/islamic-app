import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../lib/features/home/widgets/ramadan_home_card.dart';
import '../lib/features/ramadan/widgets/ramadan_dashboard_widgets.dart';
import '../lib/shared/widgets/noor_emerald_style.dart';

void main() {
  testWidgets('Ramadan home card shows Bengali details and responds to tap', (
    tester,
  ) async {
    var tapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RamadanHomeCard(
            day: 10,
            language: 'bn',
            suhoorTime: '৪:৪৮',
            iftarTime: '৫:৪২',
            onTap: () => tapped = true,
          ),
        ),
      ),
    );

    final frame = find.byKey(const Key('home_ramadan_frame'));
    final frameStyle =
        tester.widget<Container>(frame).foregroundDecoration as BoxDecoration;
    expect((frameStyle.border! as Border).top.width, 1.6);
    expect(tester.getSize(frame).height, greaterThanOrEqualTo(232));
    expect(find.text('রমজান মোবারক'), findsOneWidget);
    expect(find.text('রমজানের আমল'), findsNothing);
    final heading = tester.widget<Text>(
      find.byKey(const Key('home_ramadan_heading')),
    );
    expect(heading.data, 'রমজান মোবারক');
    expect(heading.style?.fontSize, greaterThanOrEqualTo(28));
    expect(find.text('আজ ১০তম রোজা'), findsOneWidget);
    expect(find.text('সেহরির শেষ'), findsOneWidget);
    expect(find.text('ইফতার'), findsOneWidget);
    expect(find.byType(RamadanMealTimes), findsOneWidget);
    expect(find.text('ফজরের ওয়াক্ত শুরু'), findsOneWidget);
    expect(find.text('মাগরিবের ওয়াক্ত শুরু'), findsOneWidget);

    await tester.tap(find.byKey(const Key('home_ramadan_card')));
    expect(tapped, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Ramadan home card shows preparation mode and location picker', (
    tester,
  ) async {
    var locationTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RamadanHomeCard(
            day: 0,
            isRamadan: false,
            cityName: 'Tangail',
            onLocationTap: () => locationTapped = true,
            language: 'bn',
            suhoorTime: '৪:৪৮',
            iftarTime: '৫:৪২',
            onTap: () {},
          ),
        ),
      ),
    );
    expect(find.text('রমজানের প্রস্তুতি ও আমল'), findsOneWidget);
    expect(find.text('Tangail'), findsOneWidget);
    await tester.tap(find.byKey(const Key('ramadan_card_location_picker')));
    expect(locationTapped, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Ramadan home card supports English', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RamadanHomeCard(
            day: 12,
            language: 'en',
            suhoorTime: '04:40 AM',
            iftarTime: '05:45 PM',
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.text('Ramadan Mubarak'), findsOneWidget);
    expect(find.text('Ramadan deeds'), findsNothing);
    expect(find.text('Day 12 of Ramadan'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Ramadan countdown remains without a fasting switch on Home', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 680);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RamadanHomeCard(
            day: 9,
            language: 'en',
            suhoorTime: '04:40 AM',
            iftarTime: '06:15 PM',
            onTap: () {},
            countdownLabel: 'Until iftar',
            countdownValue: const RamadanCountdownText('01:19:03'),
            cityName: 'Mirzapur, Tangail',
            onLocationTap: () {},
          ),
        ),
      ),
    );
    final label = find.text('Until iftar');
    final counter = find.text('01:19:03');
    expect(find.byType(RamadanStatusPanel), findsOneWidget);
    expect(tester.getRect(label).bottom, lessThan(tester.getRect(counter).top));
    final numberStyle = DefaultTextStyle.of(tester.element(counter)).style;
    expect(numberStyle.color, noorGold);
    expect(numberStyle.fontSize, 27);
    final city = find.byKey(const Key('ramadan_card_location_picker'));
    expect(counter, findsOneWidget);
    expect(
      tester.getRect(city).left,
      greaterThanOrEqualTo(tester.getRect(counter).right),
    );
    expect(
      tester.getRect(city).overlaps(tester.getRect(counter).inflate(10)),
      isTrue,
    );
    expect(find.byKey(const Key('home_fasting_toggle')), findsNothing);
    expect(find.text('Mark fast completed'), findsNothing);
    expect(find.text('06:15 PM'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Bengali suhoor countdown keeps location available at 2x text', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 680);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var locationTapped = false;
    var cardTapped = false;
    await tester.pumpWidget(
      MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: RamadanHomeCard(
                day: 9,
                language: 'bn',
                suhoorTime: '০৪:৪০ AM',
                iftarTime: '০৬:১৫ PM',
                onTap: () => cardTapped = true,
                countdownLabel: 'সেহরির শেষ পর্যন্ত',
                countdownValue: const RamadanCountdownText('১০:১৯:০৩'),
                cityName: 'মির্জাপুর, টাঙ্গাইল',
                onLocationTap: () => locationTapped = true,
              ),
            ),
          ),
        ),
      ),
    );
    final number = find.byType(RamadanCountdownText);
    final location = find.byKey(const Key('ramadan_card_location_picker'));
    expect(find.text('১০:১৯:০৩'), findsOneWidget);
    expect(
      tester.getRect(number).right,
      lessThan(tester.getRect(location).left),
    );
    await tester.tap(location);
    expect(locationTapped, isTrue);
    expect(cardTapped, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  testWidgets('Golden crescent gets thicker inside a fixed moon', (
    tester,
  ) async {
    const moonKey = Key('home_ramadan_moon');
    Rect? firstRect;
    int? previousThickness;
    for (var day = 1; day <= 30; day++) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: RamadanHomeCard(
              day: day,
              language: 'en',
              suhoorTime: '04:40 AM',
              iftarTime: '06:15 PM',
              onTap: () {},
            ),
          ),
        ),
      );
      final finder = find.byKey(moonKey);
      final rect = tester.getRect(finder);
      expect(rect, firstRect ??= rect);
      expect(rect.size, const Size(78, 78));
      final painter =
          tester
              .widget<CustomPaint>(
                find.descendant(of: finder, matching: find.byType(CustomPaint)),
              )
              .painter!;

      final thickness =
          (await tester.runAsync(() async {
            const scale = 3;
            final side = (rect.width * scale).round();
            final recorder = ui.PictureRecorder();
            painter.paint(
              ui.Canvas(recorder)..scale(scale.toDouble()),
              rect.size,
            );
            final picture = recorder.endRecording();
            final image = picture.toImageSync(side, side);
            try {
              final pixels = (await image.toByteData())!;
              var gold = 0;
              final centerRow = side ~/ 2;
              for (var x = 0; x < side; x++) {
                final offset = (centerRow * side + x) * 4;
                if (pixels.getUint8(offset) > 150) gold++;
              }
              return gold;
            } finally {
              image.dispose();
              picture.dispose();
            }
          }))!;
      if (previousThickness != null) {
        expect(
          thickness,
          greaterThan(previousThickness),
          reason: 'Ramadan day $day',
        );
      }
      previousThickness = thickness;
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Calendar tile opens the Ramadan destination', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RamadanCalendarHomeTile(
            language: 'bn',
            onTap: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.text('রমজানের ক্যালেন্ডার'), findsOneWidget);
    await tester.tap(find.byKey(const Key('home_ramadan_calendar_card')));
    expect(tapped, isTrue);
  });
}
