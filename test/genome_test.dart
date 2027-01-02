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

  test('filters that were merged into another keep their look', () {
    List<double> load(String id, List<num> v) => Gene.fromJson({'f': id, 'v': v})!.values;
    expect(load('gen_solid', [0, 1, 1]), [0xFF0000, 0, 0, 0]);
    expect(load('gen_solid', [1 / 3, 0.5, 1]), [0x80FF80, 0, 0, 0]);
    expect(load('gen_solid', [0.6, 0, 0.2]), [0x333333, 0, 0, 0]);
    expect(load('gen_solid', [0, 4, 1]), [0xFF0000, 0, 0, 0], reason: 'past full saturation');
    expect(load('channel_blur', [0.9, 1, 0.25, 0]), [0.9, 1, 0.25, 0, 0]);
    expect(load('channel_blur', []), [0.02, 1, 0, 0.5, 0]);
    expect(load('brightness_to_clear', [0, 0.4, 0.2, 0.7]), [0xFFE3A3, 0.3, 0.2, 0.5, 1, 1, 0.4, 0.7]);
    expect(load('brightness_to_clear', [1, 0.4, 0.2, 0.7])[4], 0);
    // What they were merged into gained settings that change nothing at first.
    expect(load('flat_color', [0x123456]), [0x123456, 0, 0, 0]);
    expect(load('gaussian_blur', [0.05]), [0.05, 1, 1, 1, 1]);
    expect(load('color_to_clear', [0xFFFFFF, 0.5, 0.1, 0.2, 1]), [0xFFFFFF, 0.5, 0.1, 0.2, 1, 0, 0.6, 1]);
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
        if (p.isChoice || p.kind == ParamKind.hue || p.wraps) expect(q, same(p));
      }
      if (p.reach != null) wider++;
    }
    expect(wider, greaterThan(500));
    // What was set with a wide range survives saving.
    final g = Gene(filterId: 'bloom').withValue(2, 20);
    expect(g.spec.params[2].max, lessThan(20));
    expect(Gene.fromJson(jsonDecode(jsonEncode(g.toJson())) as Map<String, dynamic>)!.values[2], 20);
  });

  test('custom colors are kept, saved and left alone by Randomize', () {
    final g = Gene(filterId: 'gradient_map').withValue(0, 3);
    expect(g.stops, paletteStops[3]);
    final custom = g.withValue(0, customPalette.toDouble());
    expect(custom.stops, paletteStops[3], reason: 'starts from the palette in use');
    final mine = custom.copyWith(colors: const [(0.0, 0xFF112233), (0.3, 0xFF445566), (1.0, 0xFFFFFFFF)]);
    final loaded = Gene.fromJson(jsonDecode(jsonEncode(mine.toJson())) as Map<String, dynamic>)!;
    expect(loaded.stops, mine.stops);
    // Trying a preset doesn't lose them.
    expect(mine.withValue(0, 5).stops, paletteStops[5]);
    expect(mine.withValue(0, 5).withValue(0, customPalette.toDouble()).stops, mine.stops);
    final rng = Random(2);
    for (var i = 0; i < 100; i++) {
      expect(mine.randomized(rng).stops, mine.stops);
      expect(g.randomized(rng).values.first, lessThan(customPalette));
    }
    for (final bad in [[], [[0, 1]], 'x', [[0, 1], 'no', [9, 2]]]) {
      final b = Gene.fromJson({'f': 'gradient_map', 'v': [customPalette], 'k': bad})!;
      expect(b.stops.length, greaterThanOrEqualTo(2));
      expect(b.stops.last.$1, lessThanOrEqualTo(1));
    }
  });

  test('layers move around the picture, and stay put when saved', () {
    Gene gene(String id) => Gene(filterId: id);
    String text(Genome g) => [for (final x in g.layers) x?.filterId ?? '*'].join(' ');
    final g = Genome([gene('swirl'), gene('bloom'), gene('flat_color')]);
    expect(text(g), '* swirl bloom flat_color');
    final back = g.moveLayer(3, 0);
    expect(text(back), 'flat_color * swirl bloom');
    expect(back.behind, 1);
    expect(text(back.moveLayer(1, 3)), 'flat_color swirl bloom *', reason: 'the picture moves too');
    expect(text(back.duplicate(0)), 'flat_color flat_color * swirl bloom');
    expect(text(back.duplicate(1)), 'flat_color * swirl swirl bloom');
    expect(text(back.removeAt(0)), '* swirl bloom');
    expect(text(back.removeAt(2)), 'flat_color * swirl');
    expect(text(back.add(gene('invert'))), 'flat_color * swirl bloom invert');
    expect(text(Genome.fromJson(jsonDecode(jsonEncode(back.toJson())) as List)), text(back));
    expect(g.moveLayer(1, 0).isIdle(0), isTrue, reason: 'nothing behind to swirl');
    expect(back.isIdle(0), isFalse);
  });

  test('groups wrap, take in, give back and find their way when nested', () {
    String text(Genome g) => [
          for (final x in g.layers) x?.group == null ? x?.filterId ?? '*' : '(${text(x!.group!)})',
        ].join(' ');
    final g = Genome([
      Gene(filterId: 'swirl', opacity: 0.4),
      Gene(filterId: 'flat_color', blend: BlendKind.multiply, enabled: false, seed: 5),
      Gene(filterId: 'invert'),
    ]);
    // A layer goes in a group that starts empty, and a filter keeps working.
    final a = g.wrap(1), group = a.genes[1];
    expect(text(a), '* swirl (flat_color) invert');
    expect((group.group!.start, group.blend, group.enabled, group.seed), (Start.empty, BlendKind.multiply, false, 5));
    expect((group.group!.genes.single.blend, group.group!.genes.single.enabled), (BlendKind.normal, true));
    expect(text(g.wrap(0)), '* (* swirl) flat_color invert');
    expect(text(a.ungroup(1)), text(g));
    expect(a.ungroup(1).genes[1].blend, BlendKind.multiply);

    final b = a.moveInto(2, 1);
    expect(text(b), '* swirl (flat_color invert)');
    expect(text(b.moveInto(0, 1)), '* (flat_color invert swirl)');
    final deep = b.withGroup(group.id, b.genes[1].group!.wrap(1));
    expect(text(deep), '* swirl (flat_color (* invert))');
    final inner = deep.genes[1].group!.genes[1];
    expect(deep.wayTo(inner.id)!.map((w) => w.$2), [1, 1]);
    expect(text(deep.withGroup(inner.id, Genome())), '* swirl (flat_color (*))');
    expect(deep.wayTo(-1), null);

    // A copy is a group of its own, all the way in.
    final twice = deep.duplicate(1);
    expect(twice.genes[2].id, isNot(group.id));
    expect(twice.genes[2].group!.genes[1].id, isNot(inner.id));

    final saved = Genome.fromJson(jsonDecode(jsonEncode(twice.toJson())) as List);
    expect(text(saved), text(twice));
    expect(saved.genes[1].id, group.id);
    expect(saved.genes[1].title, 'Flat color group');
    expect(Gene.group(Genome()).id, greaterThan(twice.genes[2].group!.genes[1].id));
    expect(Genome([Gene.group(Genome([], 0, Start.picture))]).canUngroup(0), isFalse);
  });

  test('sliders map to values and back', () {
    for (final p in allFilters.expand((f) => f.params)) {
      expect(p.fromSlider(p.toSlider(p.def)), closeTo(p.def, 1e-6), reason: p.name);
    }
  });
}
