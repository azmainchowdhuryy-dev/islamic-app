import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

double bearingToKaaba(double lat, double lng) {
  const r = math.pi / 180;
  final d = (39.826206 - lng) * r;
  final y = math.sin(d) * math.cos(21.422487 * r);
  final x =
      math.cos(lat * r) * math.sin(21.422487 * r) -
      math.sin(lat * r) * math.cos(21.422487 * r) * math.cos(d);
  return (math.atan2(y, x) / r + 360) % 360;
}

class QiblaScreen extends StatefulWidget {
  const QiblaScreen(this.lang, {super.key});

  final String lang;
  @override
  State<QiblaScreen> createState() => _QiblaState();
}

class _QiblaState extends State<QiblaScreen> with WidgetsBindingObserver {
  static const _sensor = EventChannel('noori/heading');
  StreamSubscription<dynamic>? _sub;
  static const _location = MethodChannel('noori/location');
  String status = 'waiting';
  double? angle, heading;
  int accuracy = 0;
  Future<void> action(String name) async {
    try {
      await _location.invokeMethod<void>(name);
    } on PlatformException {
      reset();
    }
  }

  Timer? timeout;
  bool weak = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    start();
  }

  void start() {
    if (_sub != null) return;
    status = 'waiting';
    timeout = Timer(const Duration(seconds: 25), reset);
    _sub = _sensor.receiveBroadcastStream().listen((event) {
      if (!mounted) return;
      if (event is String) {
        timeout?.cancel();
        setState(() {
          status = event;
          angle = null;
        });
        return;
      }
      final value = (event[0] as num?)?.toDouble();
      setState(() {
        angle = bearingToKaaba(event[2], event[3]);
        accuracy = (event[4] as num).ceil();
        heading =
            value == null || heading == null
                ? value
                : heading! + ((value - heading! + 540) % 360 - 180) * .35;
        weak = event[1] < 2;
      });
      timeout?.cancel();
      timeout = Timer(Duration(seconds: event[0] == null ? 15 : 4), reset);
    }, onError: (_) => reset());
  }

  void reset() {
    if (mounted)
      setState(() {
        heading = null;
        angle = null;
        status = 'retry';
        weak = false;
      });
  }

  void stop() {
    timeout?.cancel();
    _sub?.cancel();
    _sub = null;
    heading = null;
    angle = null;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      start();
    } else {
      stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bn = widget.lang == 'bn';
    final angle = this.angle;
    if (angle == null) {
      final permission = status == 'permission', off = status == 'disabled';
      return Scaffold(
        appBar: AppBar(title: Text(bn ? 'কিবলা কম্পাস' : 'Qibla compass')),
        body: Center(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(Icons.my_location, size: 68),
              const SizedBox(height: 20),
              Text(
                permission
                    ? (bn
                        ? 'কিবলার দিক জানতে সুনির্দিষ্ট লোকেশনের অনুমতি দিন। এই স্ক্রিন খোলা থাকলেই জিপিএস ব্যবহার হবে। অবস্থান সংরক্ষণ করা হবে না।'
                        : 'Allow precise location while using the compass. Your position stays on this phone and is not saved.')
                    : off
                    ? (bn ? 'জিপিএস চালু করুন' : 'Turn on GPS')
                    : status == 'retry'
                    ? (bn
                        ? 'নতুন অবস্থান পাওয়া যায়নি। খোলা জায়গায় চেষ্টা করুন।'
                        : 'No fresh GPS fix. Try outdoors.')
                    : (bn
                        ? 'জিপিএস থেকে অবস্থান নেওয়া হচ্ছে। খোলা জায়গায় অপেক্ষা করুন।'
                        : 'Waiting for a fresh GPS fix. Try outdoors.'),
                textAlign: TextAlign.center,
              ),
              if (permission)
                TextButton(
                  onPressed: () => action('request'),
                  child: Text(bn ? 'অনুমতি দিন' : 'Allow precise location'),
                ),
              if (permission || off)
                TextButton(
                  onPressed: () => action(off ? 'settings' : 'permissions'),
                  child: Text(bn ? 'সেটিংস খুলুন' : 'Open settings'),
                ),
              TextButton(
                onPressed: () {
                  stop();
                  setState(start);
                },
                child: Text(bn ? 'আবার চেষ্টা করুন' : 'Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final delta = (angle - (heading ?? 0) + 540) % 360 - 180;
    final live = heading != null;
    final aligned = live && !weak && delta.abs() < 4;
    const gold = Color(0xffffda80);
    return Scaffold(
      appBar: AppBar(title: Text(bn ? 'কিবলা কম্পাস' : 'Qibla compass')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Center(
            child: Text(
              'GPS ± $accuracy m',
              style: Theme.of(context).textTheme.titleLarge,
            ),
          ),
          Center(
            child: Text(
              '${angle.toStringAsFixed(1)}° • ${bn ? "প্রকৃত উত্তর থেকে ঘড়ির কাঁটার দিকে" : "clockwise from true north"}',
            ),
          ),
          const SizedBox(height: 22),
          Center(
            child: Container(
              width: 270,
              height: 270,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xff06382e),
                border: Border.all(color: gold, width: 2),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  for (int i = 0; i < 36; i++)
                    Transform.rotate(
                      angle: i * math.pi / 18,
                      child: Align(
                        alignment: const Alignment(0, -.97),
                        child: Container(
                          width: 2,
                          height: i % 3 == 0 ? 10 : 5,
                          color: gold,
                        ),
                      ),
                    ),
                  for (int i = 0; i < 4; i++)
                    Transform.rotate(
                      angle: (i * 90 - (heading ?? 0)) * math.pi / 180,
                      child: Align(
                        alignment: const Alignment(0, -.82),
                        child: Transform.rotate(
                          angle: ((heading ?? 0) - i * 90) * math.pi / 180,
                          child: Text(
                            'NESW'[i],
                            style: const TextStyle(
                              color: gold,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  Transform.rotate(
                    angle: delta * math.pi / 180,
                    child: Icon(
                      Icons.navigation_rounded,
                      size: 140,
                      color: aligned ? const Color(0xff76f2bd) : gold,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            !live
                ? (bn
                    ? 'সেন্সরের তথ্য নেই। স্থির চিত্রে উত্তর উপরে।'
                    : 'No sensor reading. Static view, north up.')
                : weak
                ? (bn
                    ? 'কম্পাস ক্যালিব্রেট করতে ফোনটি ৮ আকারে ঘোরান।'
                    : 'Move the phone in a figure eight to calibrate.')
                : aligned
                ? (bn ? 'কিবলার দিকে আছেন' : 'Facing Qibla')
                : '${delta > 0 ? "↻" : "↺"} ${delta.abs().round()}°',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 14),
          Text(
            bn
                ? 'ফোনের বর্তমান জিপিএস অবস্থান ব্যবহার করা হচ্ছে। ফোন সমতল রাখুন এবং চুম্বক থেকে দূরে থাকুন।'
                : 'Using live GPS. Hold the phone flat and stay away from magnets.',
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
