import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/ramadan/screens/ramadan_journal.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('numeric estimate uses provided threshold and rate', () {
    expect(estimateZakat(['১০০০০', '২০০০', '২.৫']), 250);
    expect(estimateZakat(['1999', '2000', '2.5']), 0);
    for (final v in ['NaN', 'Infinity', '-1', '', '2,50']) {
      expect(estimateZakat([v, '2000', '2.5']), isNull);
    }
    expect(estimateZakat(['20', '0', '2.5']), isNull);
  });
  testWidgets('personal dates persist, including the previous month', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    await t.pumpWidget(
      MaterialApp(
        home: RamadanJournal(
          prefs: p,
          first: DateTime.utc(2027, 2, 8),
          days: 22,
          lang: 'en',
          city: 'dhaka',
          finished: false,
        ),
      ),
    );
    final tile = find.byType(CheckboxListTile).first;
    await t.ensureVisible(tile);
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(p.getStringList('ramadan_private_2027-03-01'), ['fast']);
    await t.tap(find.byIcon(Icons.chevron_left));
    await t.pumpAndSettle();
    expect(t.widget<CheckboxListTile>(tile).value, false);
    await t.tap(tile);
    await t.pumpAndSettle();
    expect(p.getStringList('ramadan_private_2027-02-28'), ['fast']);
  });
}
