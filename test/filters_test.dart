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
      if (!{'gen_solid', 'flat_color', 'high_pass'}.contains(f.id)) {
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
              for (final q in f.params) q.isChoice ? q.def : q.fromSlider(0.55),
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

  test('a custom palette with the colors of a preset looks like the preset', () async {
    for (final (id, stops) in paletteStops.indexed) {
      if (id == customPalette) continue;
      Gene gene(int palette) =>
          Gene(filterId: 'gradient_map', values: [palette.toDouble(), 0, 0, 0, 0], colors: stops);
      final preset = await check('palette', Genome([gene(id)]));
      final custom = await check('palette', Genome([gene(customPalette)]));
      // Rainbow is a curve, which straight blends only come close to.
      expect(custom.distance(preset), lessThan(id == 9 ? 0.06 : 0.006), reason: 'palette $id');
    }
  });

  test('every filter with palettes draws a custom one', () async {
    const colors = [(0.0, 0xFF00FF00), (0.5, 0xFF0000FF), (1.0, 0xFFFF0000)];
    final some = allFilters.where((f) => f.params.any((p) => p.kind == ParamKind.palette)).toList();
    expect(some.length, 29);
    final same = <String>[];
    for (final f in some) {
      final i = f.params.indexWhere((p) => p.kind == ParamKind.palette);
      final g = Gene(filterId: f.id, seed: 7, colors: colors);
      final a = await check('palette', Genome([g.withValue(i, 0)]));
      final b = await check('palette', Genome([g.withValue(i, customPalette.toDouble())]));
      if (a.distance(b) < 0.01) same.add(f.id);
    }
    expect(same, isEmpty);
  });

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

  test('layers behind show where the picture is see-through', () async {
    Future<List<int>> corner(Genome g, {bool export = false}) async {
      final img = export ? await renderer.renderForExport(g, base, (_) {}) : await renderer.render(g, base);
      final d = (await img.toByteData())!;
      img.dispose();
      return [for (var i = 0; i < 4; i++) d.getUint8(i)];
    }

    final green = Gene(filterId: 'flat_color', values: [0x00FF00]);
    final red = Gene(filterId: 'flat_color', values: [0xFF0000]);
    final cut = Gene(filterId: 'cut_shape'), invert = Gene(filterId: 'invert');
    expect((await corner(Genome([cut]))).last, 0);
    for (final export in [false, true]) {
      Future<List<int>> at(Genome g) => corner(g, export: export);
      expect(await at(Genome([green, cut], 1)), [0, 255, 0, 255]);
      expect(await at(Genome([red, green, cut], 2)), [0, 255, 0, 255], reason: 'the front one of two');
      // Filters behind change the layers there, and those in front only the picture.
      expect(await at(Genome([green, invert, cut], 2)), [255, 0, 255, 255]);
      expect(await at(Genome([green, cut, invert], 1)), [0, 255, 0, 255]);
      expect(await at(Genome([green, cut, invert.copyWith(includesBehind: true)], 1)), [255, 0, 255, 255]);
      // Half see-through behind stays so.
      final half = await at(Genome([green.copyWith(opacity: 0.5), cut], 1));
      expect(half.last, closeTo(128, 2));
      expect(await at(Genome([green.copyWith(enabled: false), cut], 1)), [0, 0, 0, 0]);
    }
    // In front, a generated layer covers the picture.
    expect(await corner(Genome([green])), [0, 255, 0, 255]);
  });

  test('shapes leave the picture around them, and move, turn and hollow out', () async {
    Future<List<int>> at(Gene g, int x, int y) async {
      final img = await renderer.render(Genome([g]), base);
      final d = (await img.toByteData())!;
      img.dispose();
      return [for (var i = 0; i < 4; i++) d.getUint8((y * 180 + x) * 4 + i)];
    }

    final was = (await base.toByteData())!;
    for (final f in allFilters.where((f) => f.isLayer)) {
      final g = Gene(filterId: f.id).withValue(0, 0x00FF00);
      expect(await at(g, 2, 2), [for (var i = 0; i < 4; i++) closeTo(was.getUint8((2 * 180 + 2) * 4 + i), 2)],
          reason: f.id);
      if (!{'shape_ring', 'shape_moon'}.contains(f.id)) {
        expect(await at(g, 90, 120), [0, 255, 0, 255], reason: f.id);
        expect(await at(g.withValue(3, 1.2), 90, 120), isNot([0, 255, 0, 255]), reason: f.id);
      }
    }
    final bar = Gene(filterId: 'shape_rectangle', values: [0x00FF00, 0.8, 0.1, 0.5, 0.5, 0, 0, 0, 0]);
    expect(await at(bar, 40, 120), [0, 255, 0, 255]);
    expect(await at(bar.withValue(5, 90), 40, 120), isNot([0, 255, 0, 255]));
    expect(await at(bar.withValue(5, 90), 90, 70), [0, 255, 0, 255]);
    expect(await at(bar.withValue(6, 0.05), 90, 120), isNot([0, 255, 0, 255]));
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
