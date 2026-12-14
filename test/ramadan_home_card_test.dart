import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../lib/features/home/widgets/ramadan_home_card.dart';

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

    expect(find.text('রমজান মোবারক'), findsOneWidget);
    expect(find.text('রমজানের আমল'), findsOneWidget);
    expect(find.text('আজ ১০তম রোজা'), findsOneWidget);
    expect(find.text('সেহরির শেষ'), findsOneWidget);
    expect(find.text('ইফতার'), findsOneWidget);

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

    expect(find.text('RAMADAN MUBARAK'), findsOneWidget);
    expect(find.text('Ramadan deeds'), findsOneWidget);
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
            countdownText: 'Until iftar · 01:19:03',
            cityName: 'Mirzapur, Tangail',
            onLocationTap: () {},
          ),
        ),
      ),
    );
    final counter = find.text('Until iftar · 01:19:03');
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
}
