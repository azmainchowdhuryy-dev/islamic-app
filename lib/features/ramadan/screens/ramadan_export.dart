import '../../../core/localization/season.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:material_ui/material_ui.dart';
import '../../../shared/widgets/content_actions.dart' show NooriQrPainter;
import '../../../core/localization/app_strings.dart';
import '../../../core/services/ramadan_schedule.dart';

typedef MealRow = ({DateTime date, DateTime fajr, DateTime maghrib});

enum CardStyle { emerald, midnight, plum }

enum RamadanFormat { today, month, story, pdf }

String ramadanLink(String source) =>
    Uri.https('play.google.com', '/store/apps/details', {
      'id': 'com.azmain.islamic_app',
      'referrer': 'utm_source=noori&utm_medium=share&utm_campaign=$source',
    }).toString();

Future<Uint8List> renderRamadan({
  required List<MealRow> rows,
  required String place,
  required String method,
  required AppStrings strings,
  required RamadanFormat format,
  required int year,
  required int day,
  required String source,
  CardStyle design = CardStyle.emerald,
  bool draft = false,
  String? font,
}) async {
  final bn = strings.lang == 'bn', daily = format == RamadanFormat.today;
  final h =
      format == RamadanFormat.story
          ? 1920
          : daily
          ? 1350
          : 1528;
  const w = 1080;
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final (green, gold, mint, panel) = switch (daily
      ? design
      : CardStyle.emerald) {
    CardStyle.emerald => (
      const Color(0xff073b32),
      const Color(0xfff4cf80),
      const Color(0xffd8f1e5),
      const Color(0xff125349),
    ),
    CardStyle.midnight => (
      const Color(0xff111f40),
      const Color(0xffb7deff),
      const Color(0xffe7efff),
      const Color(0xff213459),
    ),
    CardStyle.plum => (
      const Color(0xff3a1934),
      const Color(0xffffce9d),
      const Color(0xffffe8eb),
      const Color(0xff582743),
    ),
  };
  void box(
    double x,
    double y,
    double width,
    double height,
    Color color, [
    double radius = 0,
  ]) {
    c.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(x, y, width, height),
        Radius.circular(radius),
      ),
      Paint()..color = color,
    );
  }

  void line(
    String s,
    double x,
    double y,
    double size, {
    Color color = Colors.white,
    double width = 950,
    bool strong = false,
  }) {
    final t = TextPainter(
      text: TextSpan(
        text: s,
        style: TextStyle(
          fontFamily: font,
          color: color,
          fontWeight: strong ? FontWeight.bold : FontWeight.normal,
          fontSize: size,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final scale = t.width > width ? width / t.width : 1.0;
    c.save();
    c.translate(x, y);
    c.scale(scale);
    t.paint(c, Offset(-t.width / 2, -t.height / 2));
    c.restore();
    t.dispose();
  }

  String d(int n) => strings.digits(n);
  String two(int n) => strings.digits(n.toString().padLeft(2, '0'));
  String clock(DateTime t) => '${two(t.hour)}:${two(t.minute)}';
  String date(DateTime t) => '${two(t.day)}/${two(t.month)}/${d(t.year)}';
  box(0, 0, 1080, h.toDouble(), green);
  box(0, 0, 1080, 10, gold);
  c.drawCircle(const Offset(86, 76), 33, Paint()..color = gold);
  c.drawCircle(const Offset(100, 65), 30, Paint()..color = green);
  line(
    'N O O R I    /    ${bn ? "রমজান" : season(strings.lang, "Ramadan")}  ${d(year)}',
    540,
    70,
    34,
    color: gold,
    strong: true,
    width: 770,
  );
  line(place, 540, 147, 55, strong: true);
  if (draft) {
    line(
      bn
          ? 'খসড়া • যাচাইয়ের আগে প্রকাশ করবেন না'
          : 'DRAFT • NOT FOR DISTRIBUTION',
      540,
      207,
      28,
      color: gold,
    );
  }
  final headings = [
    bn ? 'রোজা' : season(strings.lang, 'Day'),
    bn ? 'তারিখ' : season(strings.lang, 'Date'),
    mealName('end', strings.lang),
    mealName('iftar', strings.lang),
  ];
  if (daily) {
    final row = rows[day - 1];
    line(
      '${headings.first} ${d(day)}   ·   ${date(row.date)}',
      540,
      264,
      39,
      color: mint,
    );
    for (int i = 0; i < 2; i++) {
      final y = 352.0 + 310 * i;
      final wide = design == CardStyle.midnight;
      final x = wide ? 294.0 + 492 * i : 540.0;
      final top = wide ? 352.0 : y;
      box(
        wide ? x - 231 : 54,
        top,
        wide ? 462 : 972,
        wide ? 554 : 278,
        panel,
        design == CardStyle.plum ? 100 : 30,
      );
      if (design == CardStyle.plum) {
        for (final side in [135.0, 945.0]) {
          c.drawCircle(Offset(side, y + 139), 17, Paint()..color = gold);
        }
      }
      line(
        headings[i + 2],
        x,
        top + (wide ? 154 : 65),
        46,
        width: wide ? 414 : 760,
        color: mint,
      );
      line(
        clock(i == 0 ? row.fajr : row.maghrib),
        x,
        top + (wide ? 323 : 176),
        wide ? 112 : 128,
        width: wide ? 425 : 755,
        color: gold,
        strong: true,
      );
    }
    if (day < rows.length) {
      line(
        '${bn ? "আগামীকাল সেহরি শেষ" : "Tomorrow · Suhoor ends"}   ${clock(rows[day].fajr)}',
        540,
        1012,
        40,
        color: gold,
      );
    }
  } else {
    final step = (h - 505) / 31;
    for (int i = 0; i <= rows.length; i++) {
      final y = 240 + i * step;
      box(
        44,
        y,
        992,
        step,
        i == 0
            ? gold
            : i.isOdd
            ? const Color(0xff104a40)
            : green,
      );
      final fields =
          i == 0
              ? headings
              : [
                d(i),
                date(rows[i - 1].date),
                clock(rows[i - 1].fajr),
                clock(rows[i - 1].maghrib),
              ];
      for (int j = 0; j < 4; j++) {
        line(
          fields[j],
          [129.0, 380.0, 688.0, 930.0][j],
          y + step / 2,
          25,
          color:
              i == 0
                  ? green
                  : j == 3
                  ? gold
                  : Colors.white,
          strong: i == 0 || j == 3,
          width: [150.0, 295.0, 245.0, 180.0][j],
        );
      }
    }
  }
  final bottom = h.toDouble();
  line(
    '24h   ·   ${bn ? "গণনাপদ্ধতি" : season(strings.lang, "Calculation")}  $method',
    394,
    bottom - 198,
    27,
    width: 690,
    color: gold,
  );
  line(
    bn
        ? 'স্থানীয় সময়সূচি ও চাঁদ দেখার ঘোষণার সঙ্গে মিলিয়ে নিন।'
        : season(strings.lang, 'Check local timings and moon sighting.'),
    394,
    bottom - 140,
    25,
    width: 690,
    color: mint,
  );
  line(
    bn
        ? 'Google Play থেকে Noori ডাউনলোড করুন'
        : season(strings.lang, 'Get Noori on Google Play'),
    394,
    bottom - 73,
    31,
    width: 690,
    strong: true,
  );
  c.save();
  c.translate(800, bottom - 239);
  NooriQrPainter(ramadanLink(source)).paint(c, const Size.square(206));
  c.restore();
  final picture = rec.endRecording();
  final image = await picture.toImage(w, h);
  picture.dispose();
  try {
    final pdf = format == RamadanFormat.pdf;
    final bytes =
        (await image.toByteData(
          format: pdf ? ui.ImageByteFormat.rawRgba : ui.ImageByteFormat.png,
        ))!.buffer.asUint8List();
    return pdf ? _printPdf(bytes, w, h) : bytes;
  } finally {
    image.dispose();
  }
}

// Embed an opaque page raster to preserve Bengali shaping on A4.
Uint8List _printPdf(Uint8List rgba, int w, int h) {
  final rgb = Uint8List(w * h * 3);
  for (int i = 0, j = 0; i < rgba.length; i += 4) {
    rgb[j++] = rgba[i];
    rgb[j++] = rgba[i + 1];
    rgb[j++] = rgba[i + 2];
  }
  final data = zlib.encode(rgb);
  final out = BytesBuilder(), offsets = <int>[];
  void write(String v) => out.add(ascii.encode(v));
  void obj(String body) {
    offsets.add(out.length);
    write('${offsets.length} 0 obj\n$body\nendobj\n');
  }

  write('%PDF-1.4\n');
  obj('<< /Type /Catalog /Pages 2 0 R >>');
  obj('<< /Type /Pages /Count 1 /Kids [3 0 R] >>');
  obj(
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /XObject << /I 5 0 R >> >> /Contents 4 0 R >>',
  );
  const stream = 'q 567 0 0 802 14 20 cm /I Do Q\n';
  obj('<< /Length ${stream.length} >>\nstream\n${stream}endstream');
  offsets.add(out.length);
  write(
    '5 0 obj\n<< /Type /XObject /Subtype /Image /Width $w /Height $h /ColorSpace /DeviceRGB /BitsPerComponent 8 /Filter /FlateDecode /Length ${data.length} >>\nstream\n',
  );
  out.add(data);
  write('\nendstream\nendobj\n');
  final start = out.length;
  write('xref\n0 6\n0000000000 65535 f \n');
  for (final offset in offsets) {
    write('${offset.toString().padLeft(10, "0")} 00000 n \n');
  }
  write('trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n$start\n%%EOF\n');
  return out.takeBytes();
}
