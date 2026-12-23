import 'dart:convert';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:mutagen/engine/blend.dart';
import 'package:mutagen/engine/filters.g.dart';
import 'package:mutagen/engine/genome.dart';
import 'package:mutagen/engine/mutate.dart';

String text(Genome g) => jsonEncode(g.toJson());

void expectValid(Genome g) {
  expect(g.genes.length, lessThanOrEqualTo(maxGenes));
  for (final x in g.genes) {
    expect(x.values.length, x.spec.params.length);
    for (final (i, p) in x.spec.params.indexed) {
      expect(x.values[i], inInclusiveRange(p.min, p.max + 1e-9), reason: '${x.filterId} ${p.name}');
      if (p.isDiscrete) expect(x.values[i], x.values[i].roundToDouble());
    }
    expect(x.opacity, inInclusiveRange(0, 1));
  }
}

void main() {
  test('long random lineages stay valid and survive saving', () {
    for (var seed = 0; seed < 40; seed++) {
      final m = Mutator(Random(seed));
      var g = Genome();
      for (var i = 0; i < 60; i++) {
        g = m.mutate(g, i / 59).genome;
        expectValid(g);
      }
      expect(text(Genome.fromJson(jsonDecode(text(g)) as List)), text(g));
    }
  });

  test('locked filters are never changed, removed or reordered', () {
    for (var seed = 0; seed < 40; seed++) {
      final m = Mutator(Random(seed));
      final a = m.randomGene().copyWith(locked: true), b = m.randomGene().copyWith(locked: true);
      var g = Genome([a, m.randomGene(), b, m.randomGene()]);
      for (var i = 0; i < 60; i++) {
        g = m.mutate(g, 1).genome;
        expect(g.genes.where((x) => x.locked).toList(), [same(a), same(b)]);
      }
      g = m.breed(g, Genome([m.randomGene()])).genome;
      expect(g.genes, containsAllInOrder([same(a), same(b)]));
    }
  });

  test('new filters come only from the allowed categories', () {
    final m = Mutator(Random(1), categories: {'Glitch'});
    for (var i = 0; i < 200; i++) {
      for (final x in m.mutate(Genome(), 1).genome.genes) {
        expect(x.spec.category, 'Glitch');
      }
    }
  });

  test('with no categories and everything locked, nothing changes', () {
    final m = Mutator(Random(1), categories: {});
    final g = Genome([Gene(filterId: 'swirl', locked: true)]);
    expect(m.mutate(g, 1).genome, same(g));
    expect(m.mutate(Genome(), 1).genome.genes, isEmpty);
  });

  test('a blank canvas starts from a pattern', () {
    final m = Mutator(Random(3));
    for (var i = 0; i < 50; i++) {
      final first = m.mutate(Genome(), 0.5, blankCanvas: true).genome.genes.first;
      expect(first.spec.isGenerator, isTrue);
      expect((first.blend, first.opacity), (BlendKind.normal, 1));
    }
  });

  test('unknown filters and bad numbers in a saved recipe are tolerated', () {
    final g = Genome.fromJson([
      {'f': 'gone', 'v': []},
      {'f': 'swirl', 'v': [99999], 'b': 'nope'},
    ]);
    expect(g.genes.single.filterId, 'swirl');
    expectValid(g);
  });

  test('sliders map to values and back', () {
    for (final p in allFilters.expand((f) => f.params)) {
      expect(p.fromSlider(p.toSlider(p.def)), closeTo(p.def, 1e-6), reason: p.name);
    }
  });
}
