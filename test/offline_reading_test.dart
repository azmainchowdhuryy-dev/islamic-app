import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/hadith/screens/hadith_dua_screen.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

class _NoNetwork extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('Network access is disabled for this test');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundled surahs, verified duas and hadith load without HTTP', () async {
    final network = _NoNetwork();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await HttpOverrides.runWithHttpOverrides(() async {
      final surahs = await loadShortSurahs();
      expect(surahs, hasLength(26));
      final surah = await loadSurahByNumber(94);
      expect(surah.verses[5].number, 6);
      expect(surah.verses[5].arabic, isNotEmpty);
      expect(surah.verses[5].translation, isNotEmpty);

      final duas = await container.read(verifiedDuasProvider.future);
      expect(duas, hasLength(110));
      final ayatulKursi = duas.singleWhere(
        (dua) => dua['id'] == 'quran-2-255-adhkar',
      );
      expect(ayatulKursi['verified_by'], contains('quran.com/2/255'));

      final hadiths = await container.read(hadithListProvider.future);
      expect(hadiths, hasLength(206));
      final intentions = hadiths.singleWhere(
        (hadith) => hadith.id == 'bukhari-1',
      );
      expect(intentions.verifiedBy, endsWith('https://sunnah.com/bukhari:1'));
      expect(intentions.translationSource, contains('সংক্ষিপ্ত'));
      expect(intentions.reference, endsWith('১'));
      expect(network.attempts, 0);
    }, network);
  });
}
