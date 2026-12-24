import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mutagen/engine/blend.dart';
import 'package:mutagen/engine/filter.dart';
import 'package:mutagen/engine/filters.g.dart';
import 'package:mutagen/engine/genome.dart';

void expectValid(Gene x) {
  expect(x.values.length, x.spec.params.length);
  for (final (i, p) in x.spec.params.indexed) {
    expect(x.values[i], inInclusiveRange(p.min, p.max + 1e-9), reason: '${x.filterId} ${p.name}');
    if (p.isDiscrete) expect(x.values[i], x.values[i].roundToDouble());
  }
}

void main() {
  test('randomized settings are valid, and only settings change', () {
    final rng = Random(1);
    for (final f in allFilters) {
      final g = Gene(filterId: f.id, opacity: 0.4, blend: BlendKind.screen, mask: MaskKind.radial);
      for (var i = 0; i < 20; i++) {
        final r = g.randomized(rng);
        expectValid(r);
        expect((r.opacity, r.blend, r.mask), (0.4, BlendKind.screen, MaskKind.radial));
      }
    }
  });

  test('filters survive saving', () {
    final g = Genome([
      Gene(filterId: 'swirl', enabled: false, affects: AffectKind.hue),
      Gene(
          filterId: 'gen_plasma',
          seed: 12,
          opacity: 0.3,
          blend: BlendKind.values.last,
          mask: MaskKind.values.last,
          maskAngle: 20,
          maskInvert: true,
          fromOriginal: true),
    ]);
    String text(Genome g) => jsonEncode(g.toJson());
    expect(text(Genome.fromJson(jsonDecode(text(g)) as List)), text(g));
  });

  test('unknown filters and bad numbers in a saved picture are tolerated', () {
    final g = Genome.fromJson([
      {'f': 'gone', 'v': []},
      {'f': 'swirl', 'v': [99999], 'b': 'nope'},
    ]);
    expect(g.genes.single.filterId, 'swirl');
    expect(g.genes.single.values.first, g.genes.single.spec.params.first.highest);
  });

  test('a wider range stops at the furthest limit, and some never widen', () {
    var wider = 0;
    for (final p in allFilters.expand((f) => f.params)) {
      for (final k in [2.0, 4.0, 10.0]) {
        final q = p.stretched(k);
        expect((q.lowest, q.highest), (p.lowest, p.highest));
        expect(q.min, inInclusiveRange(p.lowest, p.min), reason: p.name);
        expect(q.max, inInclusiveRange(p.max, p.highest), reason: p.name);
        expect(q.fromSlider(q.toSlider(p.def)), closeTo(p.def, 1e-6), reason: p.name);
        if (p.kind == ParamKind.choice || p.kind == ParamKind.hue || p.wraps) expect(q, same(p));
      }
      if (p.reach != null) wider++;
    }
    expect(wider, greaterThan(500));
    // What was set with a wide range survives saving.
    final g = Gene(filterId: 'bloom').withValue(2, 20);
    expect(g.spec.params[2].max, lessThan(20));
    expect(Gene.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>)!.values[2], 20);
  });

  test('sliders map to values and back', () {
    for (final p in allFilters.expand((f) => f.params)) {
      expect(p.fromSlider(p.toSlider(p.def)), closeTo(p.def, 1e-6), reason: p.name);
    }
  });
}
