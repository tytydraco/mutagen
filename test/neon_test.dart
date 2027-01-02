import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mutagen/engine/genome.dart';
import 'package:mutagen/engine/neon.dart';
import 'package:mutagen/engine/renderer.dart';
import 'package:mutagen/engine/sample.dart';

/// Blocks of color with a little grain, the same on every run.
Uint8List _picture(int w, int h) {
  var seed = 1;
  int grain() => (seed = (seed * 1103515245 + 12345) & 0x7fffffff) >> 16 & 15;
  return Uint8List.fromList([
    for (var y = 0; y < h; y++)
      for (var x = 0; x < w; x++) ...[
        x * 200 ~/ w + grain(), //
        (x ~/ 20 + y ~/ 15).isEven ? 40 + grain() : 200 + grain(),
        y * 220 ~/ h + grain(),
        255,
      ],
  ]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // What GIMP's own code makes of the same picture, as found by compiling
  // edge-neon.c from GEGL 0.4.62 and running it.
  final expected = <(double, double), int>{
    (5.0, 1.0): 423153903,
    (60.0, 0.5): 756896744,
    (400.0, 1.0): 852035517,
    (1500.0, 3.0): 455692605,
  };
  for (final MapEntry(key: (radius, intensity), value: hash) in expected.entries) {
    test('radius $radius and intensity $intensity match GIMP', () async {
      final out = await neon(
          (pixels: _picture(160, 120), width: 160, height: 120, radius: radius, intensity: intensity, scale: 1));
      expect(out.fold(0, (h, b) => (h * 31 + b) & 0x3fffffff), hash);
    });
  }

  test('keeps transparency, and takes pictures of any size', () async {
    for (final (w, h) in [(1, 1), (3, 2), (1, 9)]) {
      final pixels = _picture(w, h)..[3] = 90;
      final out = await neon((pixels: pixels, width: w, height: h, radius: 400, intensity: 1, scale: 0.5));
      expect(out.length, pixels.length);
      expect(out[3], 90);
    }
  });

  test('a repeated result is the same as a new one', () async {
    final picture = await paintSample(300, 400), renderer = Renderer();
    final streaks = Gene(filterId: 'neon_streaks');
    Future<List<int>> draw(Renderer r, List<Gene> genes) async =>
        (await (await r.render(Genome(genes), picture)).toByteData())!.buffer.asUint8List();
    await draw(renderer, [streaks]);
    for (final genes in [
      [streaks, Gene(filterId: 'hue_sat', values: const [90, 1, 0])],
      [streaks.withValue(0, 900)],
      [Gene(filterId: 'hue_sat', values: const [90, 1, 0]), streaks],
    ]) {
      expect(await draw(renderer, genes), await draw(Renderer(), genes));
    }
  });

  test('knows when the streaks can stay as they are', () {
    final before = Gene(filterId: 'hue_sat'), streaks = Gene(filterId: 'neon_streaks'), after = Gene(filterId: 'hue_sat');
    final g = Genome([before, streaks, after]);
    expect(g.replace(2, after.withValue(0, 9)).hasSlowPartOf(g), isTrue);
    expect(g.replace(1, streaks.withValue(0, 9)).hasSlowPartOf(g), isFalse);
    expect(g.replace(0, before.withValue(0, 9)).hasSlowPartOf(g), isFalse);
    expect(g.removeAt(0).hasSlowPartOf(g), isFalse);
  });
}
