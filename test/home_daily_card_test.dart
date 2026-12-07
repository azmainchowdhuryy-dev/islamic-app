import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/home/widgets/noor_daily_ayah.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Daily reference and text wrap at 320 px with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const illustration = 'assets/images/noor_home_ayah_lantern.webp';
    const meaning = 'নিশ্চয়ই কষ্টের সাথে স্বস্তি আছে।';
    const citation = 'আল-কুরআন · সূরা আল-ইনশিরাহ · ৯৪:৬';
    var opened = false;
    await tester.pumpWidget(
      MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(2)),
              child: child!,
            ),
        home: Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              NoorDailyCard(
                title: 'আজকের আয়াত',
                text: meaning,
                source: citation,
                illustration: illustration,
                arabic: 'إِنَّ مَعَ الْعُسْرِ يُسْرًا',
                action: 'দেখুন',
                onOpen: () => opened = true,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.widget<Text>(find.text(meaning)).maxLines, isNull);
    expect(tester.widget<Text>(find.text(citation)).maxLines, isNull);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is Image && widget.image == const AssetImage(illustration),
      ),
      findsNothing,
    );
    await tester.tap(find.text(citation));
    expect(opened, isTrue);
  });
}
