import 'dart:ui' as ui;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'companion.dart';
import 'noori_text.dart';

/// Lay out complete paragraphs before sizing the PNG. Never truncate a verse,
/// citation or translation just to fit a square share target.
Future<Uint8List> renderSourceCard(
  String label,
  String arabic,
  String meaning,
  String source,
) async {
  const gold = Color(0xffffdc8d), light = Color(0xfffffaea);
  TextPainter line(
    String value,
    double size,
    Color color, {
    bool rtl = false,
    bool bold = false,
  }) => TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        color: color,
        fontSize: size,
        height: rtl ? 1.75 : 1.45,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
  )..layout(maxWidth: 896);
  final items = [
    line(label, 37, gold, bold: true),
    if (arabic.trim().isNotEmpty) line(arabic, 48, light, rtl: true),
    if (meaning.trim().isNotEmpty) line(meaning, 38, light),
    line(source, 29, gold, bold: true),
    line('Noori  ·  Quran & Prayer Times', 25, light),
  ];
  final content = items.fold<double>(0, (h, p) => h + p.height + 34) - 34;
  final height = (content + 248).ceil().clamp(1080, 100000);
  final scale = height > 6400 ? 6400 / height : 1.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale);
  final box = Rect.fromLTWH(0, 0, 1080, height.toDouble());
  canvas.drawRect(
    box,
    Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xff105743), Color(0xff04291f), Color(0xff07382c)],
      ).createShader(box),
  );
  final stroke =
      Paint()
        ..color = gold
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;
  for (final gap in [35.0, 45.0]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(box.deflate(gap), const Radius.circular(46)),
      stroke,
    );
  }
  for (final y in [87.0, height - 87.0]) {
    canvas.drawLine(Offset(410, y), Offset(510, y), stroke);
    canvas.drawLine(Offset(570, y), Offset(670, y), stroke);
    canvas.save();
    canvas.translate(540, y);
    for (int i = 0; i < 2; i++) {
      canvas.rotate(.785398);
      canvas.drawRect(const Rect.fromLTWH(-12, -12, 24, 24), stroke);
    }
    canvas.restore();
  }
  double y = (height - content) / 2;
  for (final p in items) {
    p.paint(canvas, Offset((1080 - p.width) / 2, y));
    y += p.height + 34;
    p.dispose();
  }
  final picture = recorder.endRecording();
  final img = await picture.toImage(
    (1080 * scale).ceil(),
    (height * scale).ceil(),
  );
  final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
  img.dispose();
  picture.dispose();
  return bytes!.buffer.asUint8List();
}

Future<void> shareSource(
  BuildContext c,
  String label,
  String arabic,
  String meaning,
  String source,
) async {
  try {
    final png = await renderSourceCard(label, arabic, meaning, source);
    if (!c.mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: c,
      isScrollControlled: true,
      builder:
          (d) => SafeArea(
            child: SizedBox(
              height: MediaQuery.sizeOf(d).height * .83,
              child: Column(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      child: Image.memory(
                        png,
                        width: MediaQuery.sizeOf(d).width,
                      ),
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () {
                          Navigator.pop(d, 'text');
                        },
                        icon: const Icon(Icons.notes),
                        label: NooriText(trN(c, 'লেখা', 'Text')),
                      ),
                      FilledButton.icon(
                        onPressed: () {
                          Navigator.pop(d, 'image');
                        },
                        icon: const Icon(Icons.image_outlined),
                        label: NooriText(trN(c, 'ছবি শেয়ার', 'Share image')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
    if (choice == null || !c.mounted) return;
    final render = c.findRenderObject() as RenderBox?;
    final origin =
        render == null ? null : render.localToGlobal(Offset.zero) & render.size;
    await SharePlus.instance.share(
      choice == 'image'
          ? ShareParams(
            files: [XFile.fromData(png, mimeType: 'image/png')],
            fileNameOverrides: ['Noori.png'],
            sharePositionOrigin: origin,
          )
          : ShareParams(
            text: '$label\n$arabic\n$meaning\n$source',
            sharePositionOrigin: origin,
          ),
    );
  } catch (_) {
    if (c.mounted) messageN(c, trN(c, 'শেয়ার করা যায়নি', 'Could not share'));
  }
}

class SourceActions extends StatelessWidget {
  const SourceActions(
    this.label,
    this.arabic,
    this.meaning,
    this.source, {
    super.key,
  });
  final String label, arabic, meaning, source;
  @override
  Widget build(BuildContext c) => Wrap(
    spacing: 8,
    children: [
      TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: const Color(0xffffdc8d)),
        icon: const Icon(Icons.ios_share),
        label: NooriText(
          trN(c, 'শেয়ার', 'Share', 'साझा करें', 'شیئر', 'مشاركة'),
        ),
        onPressed: () => shareSource(c, label, arabic, meaning, source),
      ),
      TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: const Color(0xffffdc8d)),
        icon: const Icon(Icons.flag_outlined),
        label: NooriText(reportLabel(c)),
        onPressed: () => reportN(c, source),
      ),
    ],
  );
}
