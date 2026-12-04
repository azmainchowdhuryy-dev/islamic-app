import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../lib/features/home/widgets/ramadan_home_card.dart';

void main() {
  testWidgets('Ramadan home card shows Bengali details and responds to tap',
      (tester) async {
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
}
