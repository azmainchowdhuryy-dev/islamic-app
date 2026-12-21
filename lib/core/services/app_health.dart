import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Local diagnostics only. Never persist errors, stack text, user IDs,
/// preferences, locations or reading history in a diagnostic record.
class AppHealth {
  static final _launch = Stopwatch();
  static SharedPreferences? _prefs;
  static int _frames = 0, _slow = 0, _sessionErrors = 0;
  static bool _ready = false;
  static void start() {
    _launch.start();
    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      record('flutter');
      previous?.call(details);
    };
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final onError = dispatcher.onError;
    dispatcher.onError = (e, stack) {
      record('dart');
      return onError?.call(e, stack) ?? false;
    };
    SchedulerBinding.instance.addTimingsCallback((timings) {
      final hz = dispatcher.views.firstOrNull?.display.refreshRate ?? 60;
      final budget = 1000000 / (hz > 0 ? hz : 60);
      for (final timing in timings) {
        _frames++;
        if (timing.buildDuration.inMicroseconds > budget ||
            timing.rasterDuration.inMicroseconds > budget)
          _slow++;
      }
    });
  }

  static void attach(SharedPreferences prefs) {
    _prefs = prefs;
  }

  static void ready() {
    if (_ready || !_launch.isRunning) return;
    _ready = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _launch.stop();
    });
  }

  static void record(String type) {
    final prefs = _prefs;
    if (prefs == null ||
        !const {'flutter', 'dart', 'schedule', 'reader'}.contains(type))
      return;
    _sessionErrors++;
    final key = 'health_v1_$type';
    try {
      unawaited(
        prefs
            .setInt(key, (prefs.getInt(key) ?? 0) + 1)
            .catchError((_) => false),
      );
    } catch (_) {
      /* error handling must not throw */
    }
  }

  static Future<Map<String, String>> report() async {
    Map<String, int>? exits;
    try {
      exits = await const MethodChannel(
        'noori/device',
      ).invokeMapMethod<String, int>('exits');
    } catch (_) {
      /* exit history is only available on recent Android devices */
    }
    return {
      'Home ready after Dart start':
          _ready ? '${_launch.elapsedMilliseconds} ms' : 'N/A',
      'Slow frames / rendered': '$_slow / $_frames',
      'Session errors': '$_sessionErrors',
      for (final code in ['flutter', 'dart', 'reader', 'schedule'])
        'Errors · $code': '${_prefs?.getInt("health_v1_$code") ?? 0}',
      'Android exits sampled': exits?['samples']?.toString() ?? 'N/A',
      'Crashes in sample': exits?['crashes']?.toString() ?? 'N/A',
      'ANRs in sample': exits?['anrs']?.toString() ?? 'N/A',
    };
  }
}
