import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// Downloads complete Mishary Rashid Alafasy surah recitations for offline use.
class SurahAudioDownloadService {
  SurahAudioDownloadService._();

  static final instance = SurahAudioDownloadService._();

  Future<File> fileForSurah(int surahNumber) async {
    if (surahNumber < 1 || surahNumber > 114) {
      throw RangeError.range(surahNumber, 1, 114, 'surahNumber');
    }
    final root = await getApplicationDocumentsDirectory();
    final directory = Directory('${root.path}/noor_surah_audio');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    final name = surahNumber.toString().padLeft(3, '0');
    return File('${directory.path}/$name.mp3');
  }

  Future<bool> isDownloaded(int surahNumber) async {
    try {
      final file = await fileForSurah(surahNumber);
      return await file.exists() && await file.length() > 1024;
    } catch (_) {
      return false;
    }
  }

  Future<File> download(int surahNumber) async {
    final destination = await fileForSurah(surahNumber);
    if (await destination.exists() && await destination.length() > 1024) {
      return destination;
    }

    final name = surahNumber.toString().padLeft(3, '0');
    final uri = Uri.https('server8.mp3quran.net', '/afs/$name.mp3');
    final temporary = File('${destination.path}.part');
    final client = http.Client();
    final sink = temporary.openWrite();

    try {
      final request = http.Request('GET', uri);
      request.headers['User-Agent'] = 'NoorPrayerTimesAndDua/1.0';
      final response = await client.send(request).timeout(
        const Duration(seconds: 45),
      );
      if (response.statusCode != 200) {
        throw HttpException('Audio server returned HTTP ${response.statusCode}.');
      }

      var received = 0;
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 45),
      )) {
        received += chunk.length;
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();

      if (received < 1024 || (response.contentLength != null &&
          received != response.contentLength)) {
        throw const FormatException('Downloaded audio file is incomplete.');
      }

      if (await destination.exists()) await destination.delete();
      return await temporary.rename(destination.path);
    } catch (_) {
      await sink.close();
      if (await temporary.exists()) await temporary.delete();
      rethrow;
    } finally {
      client.close();
    }
  }
}
