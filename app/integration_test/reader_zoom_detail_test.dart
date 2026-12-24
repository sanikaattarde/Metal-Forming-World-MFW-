// AC-2.3 and AC-2.4 on a device or simulator: how much detail a page is
// drawn with at 300%, and whether two pages show side by side. The page is
// synthetic (DEC-024), with the size of MFW's pages (684 by 972 points) and
// its small text sizes, 8 and 9 points. Whether text looks sharp stays a
// tester's judgement: the run saves a picture of the zoomed screen to judge.
//
// Build and run as in Documentation/test-evidence/READER_SAMPLES_DEVICE_EVIDENCE.md:
//   flutter build ios --simulator --debug --dart-define=MFW_ENV=local \
//     -t integration_test/reader_zoom_detail_test.dart
// The picture is reader-300.png in the app's temporary folder.
//
// Lines starting with `DEVICE:` are the facts for the test record.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mfw_app/app/theme/mfw_theme.dart';
import 'package:mfw_app/contracts/contracts.dart';
import 'package:mfw_app/features/reader/reader.dart';

void fact(String line) => debugPrint('DEVICE: $line');

const double _height = 972;

/// [pageCount] pages full of small text, in two sizes.
List<int> _textPdf(int pageCount) {
  const String line =
      'Synthetic text: press tonnage 1250 kN, die clearance 0.08 mm, '
      'blank holder force 320 kN, stroke rate 45 per minute.';
  final StringBuffer text = StringBuffer();
  for (int i = 0; i < 68; i++) {
    final int size = i.isEven ? 9 : 8;
    text.write(
      'BT /F1 $size Tf 48 ${(_height - 60 - i * 13).toStringAsFixed(0)} Td '
      '($size pt  $line) Tj ET\n',
    );
  }
  final List<String> objects = <String>[
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [${<String>[for (int i = 0; i < pageCount; i++) '${5 + i} 0 R'].join(' ')}] '
        '/Count $pageCount >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Length ${text.length} >>\nstream\n${text}endstream',
    for (int i = 0; i < pageCount; i++)
      '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 684 972] '
          '/Resources << /Font << /F1 3 0 R >> >> /Contents 4 0 R >>',
  ];
  final StringBuffer out = StringBuffer('%PDF-1.4\n');
  final List<int> offsets = <int>[];
  for (int i = 0; i < objects.length; i++) {
    offsets.add(out.length);
    out.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final int xref = out.length;
  out.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final int offset in offsets) {
    out.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\n'
    'startxref\n$xref\n%%EOF\n',
  );
  return latin1.encode(out.toString());
}

Future<void> _frames(WidgetTester tester, int count) async {
  for (int i = 0; i < count; i++) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  tearDownAll(() => fact('finished'));

  testWidgets('a page at 300% and two pages side by side [AC-2.3, AC-2.4]', (
    WidgetTester tester,
  ) async {
    final File file = File('${Directory.systemTemp.path}/fx-text.pdf');
    await file.writeAsBytes(_textPdf(6), flush: true);
    final GlobalKey shot = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: shot,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: buildMfwTheme(),
          home: ReaderScreen(
            file: LocalIssueFile(
              issueId: 'fx-text',
              fileRevision: 1,
              path: file.path,
            ),
            title: 'Synthetic issue',
            renderer: const PdfrxRenderer(),
            preferences: const _SwipeMode(),
          ),
        ),
      ),
    );
    await _frames(tester, 180);

    final double ratio = tester.view.devicePixelRatio;
    final Size screen = tester.view.physicalSize / ratio;
    fact(
      'screen ${screen.width.round()} by ${screen.height.round()} points, '
      '${ratio}x',
    );

    await tester.tap(find.widgetWithIcon(IconButton, Icons.chevron_right));
    await _frames(tester, 120);
    final int shown = find
        .descendant(
          of: find.byKey(ReaderScreen.pagesKey),
          matching: find.byType(RawImage),
        )
        .hitTestable()
        .evaluate()
        .length;
    fact('pages side by side after the cover: $shown');

    final Offset centre = tester.getCenter(find.byKey(ReaderScreen.pagesKey));
    final TestGesture a = await tester.startGesture(
      centre - const Offset(20, 0),
      pointer: 11,
    );
    final TestGesture b = await tester.startGesture(
      centre + const Offset(20, 0),
      pointer: 12,
    );
    await tester.pump();
    for (int i = 0; i < 10; i++) {
      await a.moveBy(const Offset(-15, 0));
      await b.moveBy(const Offset(15, 0));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await a.up();
    await b.up();
    await _frames(tester, 300);

    final ZoomableUnitState zoom = tester
        .stateList<ZoomableUnitState>(find.byType(ZoomableUnit))
        .firstWhere((ZoomableUnitState s) => s.scale > 1.01);
    for (final Element e
        in find
            .descendant(
              of: find.byWidget(zoom.widget),
              matching: find.byType(RawImage),
            )
            .evaluate()) {
      final ui.Image? image = (e.widget as RawImage).image;
      final Size size = (e.renderObject! as RenderBox).size;
      if (image != null) {
        final double needed = size.width * zoom.scale * ratio;
        fact(
          'at ${zoom.scale.toStringAsFixed(2)}x: page drawn '
          '${image.width} px wide, the screen shows it '
          '${needed.round()} px wide: '
          '${(100 * image.width / needed).round()}% of its detail',
        );
      }
    }
    expect(zoom.scale, closeTo(ZoomableUnit.maxScale, 0.01));

    final RenderRepaintBoundary boundary =
        shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final ui.Image picture = await boundary.toImage(pixelRatio: ratio);
    final ByteData png = (await picture.toByteData(
      format: ui.ImageByteFormat.png,
    ))!;
    final File out = File('${Directory.systemTemp.path}/reader-300.png');
    await out.writeAsBytes(png.buffer.asUint8List(), flush: true);
    fact('picture saved: ${out.path.split('/').last}');
  });
}

final class _SwipeMode implements ReaderPreferences {
  const _SwipeMode();

  @override
  Future<ReaderMode> mode() async => ReaderMode.swipe;

  @override
  Future<void> setMode(ReaderMode mode) async {}
}
