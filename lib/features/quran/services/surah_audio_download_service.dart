import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:sqflite/sqflite.dart' show getDatabasesPath;

/// Downloads complete Mishary Rashid Alafasy surah recitations for offline use.
/// A partial file is retained so a paused or interrupted transfer can resume.
class SurahAudioDownloadService {
  SurahAudioDownloadService._();

  static final instance = SurahAudioDownloadService._();

  StreamSubscription<List<int>>? _activeSubscription;
  bool _pauseRequested = false;
  bool _isPaused = false;

  bool get isPaused => _isPaused;

  void pauseDownload() {
    _pauseRequested = true;
    _activeSubscription?.pause();
    _isPaused = true;
  }

  void resumeDownload() {
    _pauseRequested = false;
    _activeSubscription?.resume();
    _isPaused = false;
  }

  Future<File> fileForSurah(int surahNumber) async {
    if (surahNumber < 1 || surahNumber > 114) {
      throw RangeError.range(surahNumber, 1, 114, 'surahNumber');
    }
    final root = await getDatabasesPath();
    final directory = Directory('$root/noor_surah_audio');
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    final name = surahNumber.toString().padLeft(3, '0');
    return File('${directory.path}/$name.mp3');
  }

  Future<File> _partialFileFor(File destination) =>
      File('${destination.path}.part');

  Future<bool> isDownloaded(int surahNumber) async {
    try {
      final file = await fileForSurah(surahNumber);
      return await file.exists() && await file.length() > 1024;
    } catch (_) {
      return false;
    }
  }

  Future<File> download(
    int surahNumber, {
    void Function(int receivedBytes, int? totalBytes)? onProgress,
  }) async {
    if (_activeSubscription != null) {
      throw StateError('Another surah download is already active.');
    }

    final destination = await fileForSurah(surahNumber);
    if (await destination.exists() && await destination.length() > 1024) {
      return destination;
    }

    final partial = await _partialFileFor(destination);
    var offset = await partial.exists() ? await partial.length() : 0;
    final name = surahNumber.toString().padLeft(3, '0');
    final uri = Uri.https('server8.mp3quran.net', '/afs/$name.mp3');
    final client = http.Client();

    try {
      final request = http.Request('GET', uri)
        ..headers['User-Agent'] = 'NoorPrayerTimesAndDua/1.1'
        ..headers['Accept'] = 'audio/mpeg';
      if (offset > 0) {
        request.headers['Range'] = 'bytes=$offset-';
      }

      final response = await client.send(request).timeout(
        const Duration(seconds: 45),
      );

      if (offset > 0 && response.statusCode == 200) {
        // The host ignored Range. Restart cleanly instead of corrupting the MP3.
        offset = 0;
      } else if (offset > 0 && response.statusCode != 206) {
        throw HttpException(
          'Audio server cannot resume this download (HTTP ${response.statusCode}).',
        );
      } else if (offset == 0 && response.statusCode != 200 &&
          response.statusCode != 206) {
        throw HttpException('Audio server returned HTTP ${response.statusCode}.');
      }

      final contentRange = response.headers['content-range'];
      final rangeMatch = contentRange == null
          ? null
          : RegExp(r'/([0-9]+)$').firstMatch(contentRange);
      final totalBytes = rangeMatch != null
          ? int.tryParse(rangeMatch.group(1)!)
          : response.contentLength == null
              ? null
              : offset + response.contentLength!;

      final sink = partial.openWrite(
        mode: offset > 0 ? FileMode.append : FileMode.write,
      );
      var receivedBytes = offset;
      final completed = Completer<void>();

      _activeSubscription = response.stream
          .timeout(const Duration(seconds: 45))
          .listen(
        (chunk) {
          sink.add(chunk);
          receivedBytes += chunk.length;
          onProgress?.call(receivedBytes, totalBytes);
        },
        onError: (Object error, StackTrace stackTrace) async {
          try {
            await sink.close();
          } catch (_) {}
          if (!completed.isCompleted) {
            completed.completeError(error, stackTrace);
          }
        },
        onDone: () async {
          try {
            await sink.flush();
            await sink.close();
            if (!completed.isCompleted) completed.complete();
          } catch (error, stackTrace) {
            if (!completed.isCompleted) {
              completed.completeError(error, stackTrace);
            }
          }
        },
        cancelOnError: true,
      );

      if (_pauseRequested) _activeSubscription?.pause();
      _isPaused = _pauseRequested;
      onProgress?.call(receivedBytes, totalBytes);
      await completed.future;

      final actualBytes = await partial.length();
      if (actualBytes < 1024 ||
          (totalBytes != null && actualBytes != totalBytes)) {
        throw const FormatException('Downloaded audio file is incomplete.');
      }

      if (await destination.exists()) await destination.delete();
      final saved = await partial.rename(destination.path);
      onProgress?.call(actualBytes, totalBytes ?? actualBytes);
      return saved;
    } catch (_) {
      // Keep the .part file so Resume can request the remaining byte range.
      rethrow;
    } finally {
      await _activeSubscription?.cancel();
      _activeSubscription = null;
      _pauseRequested = false;
      _isPaused = false;
      client.close();
    }
  }
}
