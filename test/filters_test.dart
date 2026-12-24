import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:mutagen/engine/blend.dart';
import 'package:mutagen/engine/filter.dart';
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

  for (final f in allFilters.where((f) => f.params.any((p) => p.reach != null))) {
    test('${f.id} still draws something at its furthest limits', () async {
      for (final (i, p) in f.params.indexed) {
        for (final (usual, far) in [(p.min, p.lowest), (p.max, p.highest)]) {
          if (usual == far) continue;
          // With the other settings at their defaults, or else in the middle.
          final starts = [
            Gene(filterId: f.id, seed: 7),
            Gene(filterId: f.id, seed: 7, values: [
              for (final q in f.params) q.kind == ParamKind.choice ? q.def : q.fromSlider(0.55),
            ]),
          ];
          var fine = false;
          for (final g in starts) {
            Future<double> detail(double v) async => (await check('far', Genome([g.withValue(i, v)]))).detail;
            fine = fine || await detail(usual) < 0.07 || await detail(far) > 0.02;
          }
          expect(fine, isTrue, reason: '${p.name} at $far');
        }
      }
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

  test('a very wide blur looks the same at full size', () async {
    final g = Genome([
      Gene(filterId: 'gaussian_blur').withValue(0, filterById['gaussian_blur']!.params.first.highest),
    ]);
    final large = await paintSample(1800, 2400);
    final a = await renderer.render(g, base), b = await renderer.render(g, large);
    final d = (await Fingerprint.of(a)).distance(await Fingerprint.of(b));
    for (final i in [a, b, large]) {
      i.dispose();
    }
    expect(d, lessThan(0.02));
  });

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
