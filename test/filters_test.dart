import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:mutagen/engine/blend.dart';
import 'package:mutagen/engine/filters.g.dart';
import 'package:mutagen/engine/genome.dart';
import 'package:mutagen/engine/renderer.dart';
import 'package:mutagen/engine/sample.dart';

import 'fingerprint.dart';

/// Set SHEET_DIR to also write each result as raw RGBA, to look at.
final sheetDir = Platform.environment['SHEET_DIR'];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final renderer = Renderer();
  late ui.Image base;
  late Fingerprint before;

  Future<Fingerprint> check(String name, Genome g) async {
    final img = await renderer.render(g, base);
    expect((img.width, img.height), (base.width, base.height));
    if (sheetDir != null) {
      final d = (await img.toByteData())!;
      File('$sheetDir/$name.rgba').writeAsBytesSync(Uint8List.sublistView(d));
    }
    final f = await Fingerprint.of(img);
    img.dispose();
    return f;
  }

  setUpAll(() async {
    base = await paintSample(180, 240);
    before = await Fingerprint.of(base);
    await renderer.init();
  });

  test('an empty recipe returns the picture unchanged', () async {
    expect((await check('_original', Genome())).distance(before), lessThan(0.01));
  });

  for (final f in allFilters) {
    test('${f.id} changes the picture at its default settings', () async {
      final r = await check(f.id, Genome([Gene(filterId: f.id, seed: 7)]));
      // High pass is mid-grey by design, except at edges.
      if (!{'gen_solid', 'high_pass'}.contains(f.id)) {
        expect(r.isNearlyBlank, isFalse, reason: 'blank result');
      }
      // Fine texture barely moves a 16-pixel summary, so this bar is low.
      expect(r.distance(before), greaterThan(0.0005), reason: 'no visible change');
    });
  }

  for (final b in BlendKind.values) {
    test('blend ${b.name}', () async {
      await check('~blend_${b.name}', Genome([Gene(filterId: 'gen_plasma', blend: b)]));
    });
  }

  for (final m in MaskKind.values) {
    test('mask ${m.name}', () async {
      await check('~mask_${m.name}', Genome([Gene(filterId: 'invert', mask: m)]));
    });
  }

  for (final a in AffectKind.values) {
    test('affects ${a.name}', () async {
      await check('~affects_${a.name}', Genome([Gene(filterId: 'gen_plasma', affects: a)]));
    });
  }

  test('a filter can start from the original picture', () async {
    final r = await check('_original_source', Genome([
      Gene(filterId: 'gen_solid'),
      Gene(filterId: 'hue_sat', values: const [0, 1, 0], fromOriginal: true),
    ]));
    expect(r.distance(before), lessThan(0.01));
  });

  test('zero opacity leaves the picture alone', () async {
    final r = await check('_zero', Genome([Gene(filterId: 'invert', opacity: 0)]));
    expect(r.distance(before), lessThan(0.01));
  });

  test('multiply by itself darkens to the square', () async {
    // Invert at zero strength is the identity, so this multiplies a by a.
    final g = Genome([Gene(filterId: 'invert', values: const [0, 0, 0, 0], blend: BlendKind.multiply)]);
    final img = await renderer.render(g, base);
    final a = (await base.toByteData())!, b = (await img.toByteData())!;
    for (var i = 0; i < a.lengthInBytes; i += 4001) {
      final x = a.getUint8(i) / 255;
      if (i % 4 != 3) expect(b.getUint8(i) / 255, closeTo(x * x, 0.012));
    }
  });
}
