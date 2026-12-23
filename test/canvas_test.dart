import 'dart:convert';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:mutagen/engine/blend.dart';
import 'package:mutagen/engine/canvas.dart';
import 'package:mutagen/engine/genome.dart';
import 'package:mutagen/engine/mutate.dart';
import 'package:mutagen/engine/renderer.dart';
import 'package:mutagen/session.dart';
import 'package:mutagen/ui/canvas_page.dart';
import 'package:mutagen/ui/crop_box.dart';
import 'package:mutagen/ui/size_fields.dart';
import 'package:mutagen/ui/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const red = 0xFFFF0000, green = 0xFF00FF00, blue = 0xFF0000FF, white = 0xFFFFFFFF, black = 0xFF000000;

/// 80 by 40: red, green over blue, white.
ui.Image corners() {
  final rec = ui.PictureRecorder();
  final c = ui.Canvas(rec);
  for (final (x, y, color) in [(0.0, 0.0, red), (40.0, 0.0, green), (0.0, 20.0, blue), (40.0, 20.0, white)]) {
    c.drawRect(Rect.fromLTWH(x, y, 40, 20), Paint()..color = Color(color));
  }
  return rec.endRecording().toImageSync(80, 40);
}

/// The colors a quarter of the way in from each corner, read like text.
Future<List<int>> look(CanvasSpec s, {double inset = 0.25}) async {
  final photo = corners();
  final out = s.draw(photo);
  expect((out.width, out.height), (s.width, s.height));
  final d = (await out.toByteData())!;
  int at(double x, double y) {
    final i = ((y * out.height).floor() * out.width + (x * out.width).floor()) * 4;
    return d.getUint8(i + 3) << 24 | d.getUint8(i) << 16 | d.getUint8(i + 1) << 8 | d.getUint8(i + 2);
  }

  return [at(inset, inset), at(1 - inset, inset), at(inset, 1 - inset), at(1 - inset, 1 - inset)];
}

void main() {
  const plain = CanvasSpec(width: 80, height: 40);

  test('turning and mirroring match what is seen', () async {
    expect(await look(plain), [red, green, blue, white]);
    expect(await look(plain.turned()), [blue, red, white, green]);
    expect(await look(plain.mirrored()), [green, red, white, blue]);
    expect(await look(plain.turned().mirrored()), [red, blue, green, white]);
    expect(await look(plain.turned().flipped()), [white, green, blue, red]);
    var s = plain.copyWith(crop: const Rect.fromLTWH(0.1, 0.2, 0.3, 0.4));
    for (var i = 0; i < 4; i++) {
      s = s.turned();
    }
    expect((s.turns, s.width), (0, 80));
    expect(s.crop.left, closeTo(0.1, 1e-9));
  });

  test('crop, fit, border and background', () async {
    expect(await look(plain.copyWith(crop: const Rect.fromLTWH(0.5, 0, 0.5, 0.5))), List.filled(4, green));
    // A square canvas for a wide photo.
    final square = plain.copyWith(width: 60, height: 60, background: black);
    expect(await look(square, inset: 0.05), [red, green, blue, white]);
    expect(await look(square.copyWith(fit: CanvasFit.contain), inset: 0.05), List.filled(4, black));
    expect(await look(square.copyWith(fit: CanvasFit.contain), inset: 0.35), [red, green, blue, white]);
    expect(await look(square.copyWith(fit: CanvasFit.stretch), inset: 0.05), [red, green, blue, white]);
    expect(await look(plain.copyWith(margin: 0.2, background: 0), inset: 0.05), List.filled(4, 0));
    // Straightening never uncovers a corner.
    expect(await look(plain.copyWith(angle: 30, background: black), inset: 0.01), isNot(contains(black)));
  });

  test('saving, limits and scale', () {
    final s = plain.turned().mirrored().copyWith(angle: 3, margin: 0.1, background: 0x80112233, fit: CanvasFit.contain);
    expect(CanvasSpec.fromJson(jsonDecode(jsonEncode(s.toJson())))!.toJson(), s.toJson());
    expect(CanvasSpec.fromJson({'w': 0, 'h': 10}), isNull);
    expect(CanvasSpec.fromJson(null), isNull);
    expect(plain.scaled(2).width, 160);
    final big = const CanvasSpec(width: 6000, height: 4000).scaled(2);
    expect(CanvasSpec.allows(big.width - 1, big.height - 1), isTrue);
    for (final (name, w, h) in canvasPresets) {
      expect(CanvasSpec.allows(w, h), isTrue, reason: name);
    }
  });

  test('mutation keeps to its settings', () {
    final m = Mutator(Random(2), blendGroups: {'Darken'}, limit: 3, masks: false);
    var g = Genome();
    for (var i = 0; i < 300; i++) {
      g = m.mutate(g, 1).genome;
      expect(g.genes.length, lessThanOrEqualTo(3));
      for (final x in g.genes) {
        expect(x.blend == BlendKind.normal || x.blend.group == 'Darken', isTrue, reason: x.blend.label);
        expect((x.mask, x.affects), (MaskKind.none, AffectKind.all));
      }
    }
  });

  testWidgets('flattening keeps the look and can be undone', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = Session(rng: Random(5));
    await tester.runAsync(() async {
      final png = await corners().toByteData(format: ui.ImageByteFormat.png);
      s.openImage(png!.buffer.asUint8List()).ignore();
      while (!s.isReady) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      final invert = Genome([Gene(filterId: 'invert')]);
      s.adopt(invert, 'Invert').ignore();
      s.setCanvas(s.canvas.turned()).ignore();
      Future<Fingerprint> now() async => Fingerprint.of(await s.renderer.render(s.current.genome, s.work));
      final look = await now();
      await s.flatten((_) {});
      expect(s.current.genome.genes, isEmpty);
      expect((s.nodes.length, s.canvas.width), (1, 40));
      expect((await now()).distance(look), lessThan(0.01));
      expect(s.canFlatten, isFalse);
      await s.unflatten();
      expect(s.current.genome, same(invert));
      expect((s.nodes.length, s.canvas.turns, s.canUnflatten), (2, 1, false));
      expect((await now()).distance(look), lessThan(0.01));
    });
    s.dispose();
  });

  testWidgets('the canvas page sets an exact size, and saving uses it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final s = Session(rng: Random(5));
    await tester.runAsync(() async {
      final png = await corners().toByteData(format: ui.ImageByteFormat.png);
      s.openImage(png!.buffer.asUint8List()).ignore();
      while (!s.isReady) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    });
    CanvasSpec? spec;
    await tester.pumpWidget(MaterialApp(
      theme: appTheme(),
      home: Builder(
        builder: (context) => TextButton(
          onPressed: () async => spec =
              await Navigator.push<CanvasSpec>(context, MaterialPageRoute(builder: (_) => CanvasPage(session: s))),
          child: const Text('go'),
        ),
      ),
    ));
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    final fields = find.descendant(of: find.byType(SizeFields), matching: find.byType(TextField));
    String text(int i) => tester.widget<TextField>(fields.at(i)).controller!.text;
    await tester.enterText(fields.first, '300');
    await tester.pumpAndSettle();
    expect(text(1), '150', reason: 'linked sides keep the shape');
    await tester.tap(find.byIcon(Icons.link));
    await tester.pump();
    await tester.enterText(fields.last, '300');
    await tester.pumpAndSettle();
    expect((text(0), text(1)), ('300', '300'));
    var crop = tester.widget<CropBox>(find.byType(CropBox));
    expect(crop.crop.width, closeTo(0.5, 1e-9), reason: 'half of a 2:1 photo is square');
    // Drag the box to the left edge.
    await tester.drag(find.byType(CropBox), const Offset(-600, 0));
    await tester.pumpAndSettle();
    crop = tester.widget<CropBox>(find.byType(CropBox));
    expect(crop.crop.left, 0);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect((spec!.width, spec!.height), (300, 300));

    await tester.runAsync(() async {
      s.setCanvas(spec!).ignore();
      s.change(() {
        s.saveAsJpeg = true;
        s.saveScale = 0.5;
      });
      final file = img.decodeJpg(await s.export((_) {}))!;
      expect((file.width, file.height), (150, 150));
      final p = file.getPixel(75, 20);
      expect((p.r > 200, p.g < 60, p.b < 60), (true, true, true), reason: '$p');
    });
    expect(tester.takeException(), isNull);
    s.dispose();
  });
}
