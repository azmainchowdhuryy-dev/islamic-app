import '../../core/services/content_links.dart';
import 'package:qr/qr.dart';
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
  String source, {
  int theme = 0,
  bool story = false,
}) async {
  const palettes = [
    [0xff105743, 0xff04291f],
    [0xff173969, 0xff081426],
    [0xff602146, 0xff230e23],
    [0xff743622, 0xff28140f],
    [0xff154759, 0xff041722],
    [0xff503875, 0xff190d29],
    [0xff485031, 0xff111b0e],
    [0xff3b4653, 0xff101316],
    [0xff733441, 0xff320d15],
    [0xff324559, 0xff113638],
  ];
  final tones = palettes[theme];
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
        fontFamily: 'Roboto',
        fontFamilyFallback: const [
          'Noto Sans Bengali',
          'Noto Naskh Arabic',
          'Noto Sans Devanagari',
        ],
        fontSize: size,
        height: rtl ? 1.75 : 1.45,
        fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
      ),
    ),
    textAlign: TextAlign.center,
    textDirection:
        rtl || RegExp(r'^[^a-zA-Z০-৯অ-হ]*[ء-ي]').hasMatch(value)
            ? TextDirection.rtl
            : TextDirection.ltr,
  )..layout(maxWidth: 896);
  final items = [
    line(label, 37, gold, bold: true),
    if (arabic.trim().isNotEmpty) line(arabic, 48, light, rtl: true),
    if (meaning.trim().isNotEmpty) line(meaning, 38, light),
    line(source, 29, gold, bold: true),
    line('Noori  ·  Quran & Prayer Times', 25, light),
  ];
  final content = items.fold<double>(0, (h, p) => h + p.height + 34) - 34;
  final height = (content + 248).ceil().clamp(story ? 1920 : 1080, 100000);
  final width = story ? (height * 9 / 16).ceil() : 1080;
  final scale =
      width > 1080
          ? 1080 / width
          : height > 6400
          ? 6400 / height
          : 1.0;
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(scale);
  final box = Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble());
  canvas.drawRect(
    box,
    Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(tones.first), Color(tones.last), Color(tones.first)],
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
    canvas.drawLine(
      Offset(width / 2 - 130, y),
      Offset(width / 2 - 30, y),
      stroke,
    );
    canvas.drawLine(
      Offset(width / 2 + 30, y),
      Offset(width / 2 + 130, y),
      stroke,
    );
    canvas.save();
    canvas.translate(width / 2, y);
    for (int i = 0; i < 2; i++) {
      canvas.rotate(.785398);
      canvas.drawRect(const Rect.fromLTWH(-12, -12, 24, 24), stroke);
    }
    canvas.restore();
  }
  double y = (height - content) / 2;
  for (final p in items) {
    p.paint(canvas, Offset((width - p.width) / 2, y));
    y += p.height + 34;
    p.dispose();
  }
  final picture = recorder.endRecording();
  final img = await picture.toImage(
    (width * scale).ceil(),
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
  String source, {
  String? path,
  String? customText,
}) async {
  try {
    final link =
        path == null
            ? null
            : publicLink(path, Localizations.localeOf(c).languageCode);
    int theme = 0;
    bool story = false;
    int generation = 0;
    var png = await renderSourceCard(label, arabic, meaning, source);
    if (!c.mounted) return;
    final choice = await showModalBottomSheet<String>(
      context: c,
      isScrollControlled: true,
      builder:
          (d) => StatefulBuilder(
            builder: (d, refresh) {
              Future<void> update(int index, bool tall) async {
                final ticket = ++generation;
                final next = await renderSourceCard(
                  label,
                  arabic,
                  meaning,
                  source,
                  theme: index,
                  story: tall,
                );
                if (d.mounted && ticket == generation)
                  refresh(() {
                    theme = index;
                    story = tall;
                    png = next;
                  });
              }

              return SafeArea(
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
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                            onPressed: () => update((theme + 9) % 10, story),
                            icon: const Icon(Icons.chevron_left),
                          ),
                          Text('${theme + 1} / 10'),
                          IconButton(
                            onPressed: () => update((theme + 1) % 10, story),
                            icon: const Icon(Icons.chevron_right),
                          ),
                          ChoiceChip(
                            label: const Text(
                              '9:16',
                              style: TextStyle(fontFamily: 'Roboto'),
                            ),
                            selected: story,
                            onSelected: (v) => update(theme, v),
                          ),
                        ],
                      ),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          if (link != null) ...[
                            IconButton(
                              tooltip: 'URL',
                              icon: const Icon(Icons.link),
                              onPressed: () => Navigator.pop(d, 'link'),
                            ),
                            IconButton(
                              tooltip: 'QR',
                              icon: const Icon(Icons.qr_code),
                              onPressed: () => Navigator.pop(d, 'qr'),
                            ),
                          ],
                          OutlinedButton.icon(
                            onPressed: () {
                              Navigator.pop(d, 'text');
                            },
                            icon: const Icon(Icons.notes),
                            label: UiCaption(trN(c, 'লেখা', 'Text')),
                          ),
                          FilledButton.icon(
                            onPressed: () {
                              Navigator.pop(d, 'image');
                            },
                            icon: const Icon(Icons.image_outlined),
                            label: UiCaption(
                              trN(c, 'ছবি শেয়ার', 'Share image'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
    );
    if (choice == null || !c.mounted) return;
    final render = c.findRenderObject() as RenderBox?;
    final origin =
        render == null ? null : render.localToGlobal(Offset.zero) & render.size;
    await SharePlus.instance.share(
      choice == 'image' || choice == 'qr'
          ? ShareParams(
            files: [
              XFile.fromData(
                choice == 'qr' ? await NooriQrPainter(link!).png() : png,
                mimeType: 'image/png',
              ),
            ],
            text: link,
            fileNameOverrides: ['Noori.png'],
            sharePositionOrigin: origin,
          )
          : ShareParams(
            text:
                choice == 'link'
                    ? link
                    : [
                      customText ?? '$label\n$arabic\n$meaning\n$source',
                      if (link != null) link,
                    ].join('\n'),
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
    this.path,
    super.key,
  });
  final String? path;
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
        onPressed:
            () => shareSource(c, label, arabic, meaning, source, path: path),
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

class NooriQrPainter extends CustomPainter {
  final QrImage image;
  NooriQrPainter(String text)
    : image = QrImage(
        QrCode.fromData(data: text, errorCorrectLevel: QrErrorCorrectLevel.M),
      );
  @override
  void paint(Canvas c, Size size) {
    final count = image.moduleCount;
    final paint =
        Paint()
          ..isAntiAlias = false
          ..color = Colors.white;
    c.drawRect(Offset.zero & size, paint);
    paint.color = Colors.black;
    final scale = size.shortestSide / (count + 8);
    for (int r = 0; r < count; r++)
      for (int col = 0; col < count; col++) {
        if (image.isDark(r, col))
          c.drawRect(
            Rect.fromLTWH((col + 4) * scale, (r + 4) * scale, scale, scale),
            paint,
          );
      }
  }

  Future<Uint8List> png() async {
    final side = (image.moduleCount + 8) * 16;
    final recorder = ui.PictureRecorder();
    paint(Canvas(recorder), Size.square(side.toDouble()));
    final picture = recorder.endRecording();
    final raster = await picture.toImage(side, side);
    final bytes = await raster.toByteData(format: ui.ImageByteFormat.png);
    raster.dispose();
    picture.dispose();
    return bytes!.buffer.asUint8List();
  }

  @override
  bool shouldRepaint(NooriQrPainter old) => old.image != image;
}
