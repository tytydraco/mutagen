import 'dart:math' as math;

import 'blend.dart';
import 'filter.dart';
import 'filters.g.dart';
import 'genome.dart';

typedef Mutant = ({Genome genome, String label});

/// How many filters mutation will stack up, and how many you can.
const maxGenes = 10, maxGenesByHand = 24;

/// Makes variations of a [Genome].
class Mutator {
  Mutator(
    this.rng, {
    Set<String>? categories,
    Set<String>? blendGroups,
    this.limit = maxGenes,
    this.masks = true,
  })  : _blends = [
          for (final b in BlendKind.values)
            if (blendGroups == null || blendGroups.contains(b.group)) b,
        ],
        _pool = [
          for (final f in allFilters)
            if (categories == null || categories.contains(f.category)) f,
        ];

  final math.Random rng;
  final List<FilterSpec> _pool;
  final List<BlendKind> _blends;

  /// The most filters to stack up.
  final int limit;

  /// Whether filters may be kept to part of the picture or of its color.
  final bool masks;

  double _between(double a, double b) => a + (b - a) * rng.nextDouble();
  bool _chance(double p) => rng.nextDouble() < p;
  T _pick<T>(List<T> l) => l[rng.nextInt(l.length)];

  /// Roughly normal, most values within -1..1.
  double _jitter() => (rng.nextDouble() + rng.nextDouble() + rng.nextDouble()) * 2 / 1.5 - 2;

  /// [wildness] 0 nudges a setting or two; 1 restructures the recipe.
  Mutant mutate(Genome parent, double wildness, {bool blankCanvas = false}) {
    if (blankCanvas && parent.genes.isEmpty) return _fromNothing(wildness);
    var genome = parent;
    final labels = <String>[];
    final steps = 1 + (rng.nextDouble() * (0.6 + wildness * 3)).floor();
    for (var i = 0; i < steps; i++) {
      final r = _step(genome, wildness);
      if (r == null) continue;
      genome = r.genome;
      labels.add(r.label);
    }
    // Everything locked, or no filters allowed: nothing can change.
    // "Bloom, Bloom tuned" says no more than "Bloom".
    final said = <String>[];
    for (final l in labels) {
      if (!said.any((s) => l.startsWith(s) || s.startsWith(l))) said.add(l);
    }
    return (genome: genome, label: said.take(2).join(', '));
  }

  Mutant? _step(Genome g, double w) {
    final free = [for (final (i, x) in g.genes.indexed) if (!x.locked) i];
    final n = g.genes.length;
    final canAdd = _pool.isNotEmpty && n < limit;
    final weights = <Mutant Function(), double>{
      if (canAdd) () => _add(g): n == 0 ? 10 : (n < 3 ? 3.2 : 1.6) * (0.5 + w),
      if (free.isNotEmpty) ...{
        () => _tweak(g, _pick(free), w): 3,
        () => _reblend(g, _pick(free)): 1.1 * (0.4 + w),
        if (masks) () => _remask(g, _pick(free)): 0.6 * (0.4 + w),
        if (n > 1) () => _remove(g, _pick(free)): (n > 5 ? 2.0 : 0.6) * (0.3 + w),
        if (_pool.isNotEmpty) () => _swap(g, _pick(free)): 0.8 * w + 0.1,
      },
      if (free.length > 1) () => _reorder(g, free): 0.7 * w + 0.1,
    };
    if (weights.isEmpty) return null;
    var t = rng.nextDouble() * weights.values.reduce((a, b) => a + b);
    for (final e in weights.entries) {
      if ((t -= e.value) <= 0) return e.key();
    }
    return weights.keys.last();
  }

  /// A fresh gene, its settings drawn around the defaults.
  Gene randomGene([FilterSpec? of]) {
    final spec = of ?? _pickFilter();
    final (blend, opacity) = _blendFor(spec);
    final gene = Gene(
      filterId: spec.id,
      values: [for (final p in spec.params) _randomValue(p)],
      seed: rng.nextInt(1000).toDouble(),
      blend: blend,
      opacity: opacity,
    );
    final special = masks && _chance(0.12)
        ? gene.copyWith(affects: _pick(AffectKind.values.sublist(1)))
        // Over the result so far, this only shows when something lets it through.
        : gene.copyWith(fromOriginal: blend != BlendKind.normal && _chance(0.08));
    return masks && _chance(0.18) ? _withMask(special) : special;
  }

  /// The same filter, used the same way, with new settings.
  Gene redraw(Gene gene) => gene.copyWith(
        values: [for (final p in gene.spec.params) _randomValue(p)],
        seed: rng.nextInt(1000).toDouble(),
      );

  /// Picks the category first, so big categories don't crowd out small ones.
  FilterSpec _pickFilter() {
    final cats = _pool.map((f) => f.category).toSet().toList();
    final c = _pick(cats);
    // Generators cover the picture, so they come up a little less.
    final cat = c == 'Generate' && _chance(0.4) ? _pick(cats) : c;
    return _pick(_pool.where((f) => f.category == cat).toList());
  }

  double _randomValue(ParamSpec p) {
    if (p.isDiscrete) return p.fromSlider(rng.nextDouble());
    if (p.wraps) return p.fromSlider(rng.nextDouble());
    final d = p.toSlider(p.def);
    return p.fromSlider(_chance(0.7) ? d + _jitter() * 0.3 : rng.nextDouble());
  }

  (BlendKind, double) _blendFor(FilterSpec f) {
    const rich = [
      BlendKind.overlay, BlendKind.softLight, BlendKind.hardLight, BlendKind.screen, //
      BlendKind.multiply, BlendKind.difference, BlendKind.exclusion, BlendKind.grainMerge,
      BlendKind.grainExtract, BlendKind.color, BlendKind.luminosity, BlendKind.lighten,
      BlendKind.darken, BlendKind.linearLight, BlendKind.dodge, BlendKind.hue,
      BlendKind.negation, BlendKind.pinLight, BlendKind.vividLight, BlendKind.divide,
      BlendKind.interpolate, BlendKind.softDodge, BlendKind.softBurn, BlendKind.geometricMean,
      BlendKind.gammaDark, BlendKind.gammaLight, BlendKind.hueShift, BlendKind.addColor,
      BlendKind.lumaMultiply, BlendKind.lumaScreen, BlendKind.equivalence, BlendKind.lighterColor,
      BlendKind.darkerColor, BlendKind.overflow, BlendKind.interference, BlendKind.rings,
    ];
    final some = [for (final b in rich) if (_blends.contains(b)) b];
    // With only plain modes allowed, patterns show through by fading.
    if (some.isEmpty) return (BlendKind.normal, f.isGenerator ? _between(0.2, 0.6) : 1);
    if (f.isGenerator) return (_pick(some), _between(0.35, 0.95));
    final plain = switch (f.category) { 'Layer' => 0.3, 'Distort' => 0.75, _ => 0.65 };
    return _chance(plain)
        ? (BlendKind.normal, _chance(0.7) ? 1.0 : _between(0.5, 1))
        : (_pick(some), _between(0.4, 1));
  }

  Gene _withMask(Gene g) => g.copyWith(
        mask: _pick(MaskKind.values.sublist(1)),
        maskPosition: _between(0.3, 0.7),
        maskSoftness: _between(0.02, 0.35),
        maskScale: _between(1.5, 10),
        maskAngle: _between(0, 360),
        maskInvert: rng.nextBool(),
      );

  Mutant _add(Genome g) {
    final gene = randomGene();
    // Never slip in ahead of a locked gene: that would change what it does.
    final floor = g.genes.lastIndexWhere((x) => x.locked) + 1;
    final at = floor + rng.nextInt(g.genes.length - floor + 1);
    return (genome: g.insert(_chance(0.6) ? g.genes.length : at, gene), label: gene.spec.name);
  }

  Mutant _tweak(Genome g, int i, double w) =>
      (genome: g.replace(i, tweakGene(g.genes[i], w)), label: '${g.genes[i].spec.name} tuned');

  Gene tweakGene(Gene gene, double w) {
    final spec = gene.spec;
    final sigma = 0.07 + 0.35 * w;
    final values = [...gene.values];
    final force = spec.params.isEmpty ? 0 : rng.nextInt(spec.params.length);
    for (final (i, p) in spec.params.indexed) {
      if (i != force && !_chance(0.35 + 0.3 * w)) continue;
      if (p.kind == ParamKind.choice) {
        if (_chance(0.3 + 0.5 * w)) values[i] = p.fromSlider(rng.nextDouble());
        continue;
      }
      var t = p.toSlider(values[i]) + _jitter() * sigma;
      if (p.wraps) t -= t.floor();
      var v = p.fromSlider(t);
      // Whole numbers would otherwise often round back to where they were.
      if (p.kind == ParamKind.whole && v == values[i]) {
        v = (v + (rng.nextBool() ? 1 : -1)).clamp(p.min, p.max);
      }
      values[i] = v;
    }
    return gene.copyWith(
      values: values,
      seed: _chance(0.15 + 0.4 * w) ? rng.nextInt(1000).toDouble() : null,
      opacity: _chance(0.3) ? (gene.opacity + _jitter() * sigma).clamp(0.15, 1.0) : null,
    );
  }

  Mutant _reblend(Genome g, int i) {
    final gene = g.genes[i];
    final (b, o) = _blendFor(gene.spec);
    final blend = b == gene.blend && _blends.isNotEmpty ? _pick(_blends) : b;
    return (
      genome: g.replace(i, gene.copyWith(blend: blend, opacity: o)),
      label: '${gene.spec.name}: ${blend.label}',
    );
  }

  Mutant _remask(Genome g, int i) {
    final gene = g.genes[i];
    final m = gene.mask != MaskKind.none && _chance(0.4)
        ? gene.copyWith(mask: MaskKind.none)
        : _withMask(gene);
    return (genome: g.replace(i, m), label: '${gene.spec.name}: ${m.mask.label.toLowerCase()}');
  }

  Mutant _remove(Genome g, int i) =>
      (genome: g.removeAt(i), label: 'No ${g.genes[i].spec.name.toLowerCase()}');

  Mutant _swap(Genome g, int i) {
    final gene = randomGene();
    return (genome: g.replace(i, gene), label: gene.spec.name);
  }

  Mutant _reorder(Genome g, List<int> free) {
    final a = _pick(free), b = _pick([...free]..remove(a));
    final genome = g.replace(a, g.genes[b]).replace(b, g.genes[a]);
    return (genome: genome, label: 'Reordered');
  }

  Mutant _fromNothing(double w) {
    final gens = allFilters.where((f) => f.isGenerator && f.id != 'gen_solid').toList();
    final first = randomGene(_pick(gens)).copyWith(
        blend: BlendKind.normal, opacity: 1, mask: MaskKind.none);
    var genome = Genome([first]);
    if (_chance(0.6)) genome = genome.insert(1, randomGene(_pick(gens)));
    if (_pool.isNotEmpty) {
      for (var i = 0; i < 1 + (w * 3 * rng.nextDouble()).round(); i++) {
        genome = genome.insert(genome.genes.length, randomGene());
      }
    }
    return (genome: genome, label: genome.genes.take(2).map((g) => g.spec.name).join(', '));
  }

  /// Mixes two recipes, keeping each one's own order.
  Mutant breed(Genome a, Genome b) {
    final out = <Gene>[];
    var i = 0, j = 0;
    while (i < a.genes.length || j < b.genes.length) {
      final fromA = j >= b.genes.length || (i < a.genes.length && rng.nextBool());
      final gene = fromA ? a.genes[i++] : b.genes[j++];
      if (gene.locked || _chance(0.6)) out.add(gene);
    }
    if (out.isEmpty) out.addAll([...a.genes.take(1), ...b.genes.take(1)]);
    while (out.length > math.max(limit, 1)) {
      final k = out.indexWhere((g) => !g.locked);
      if (k < 0) break;
      out.removeAt(k);
    }
    final child = Genome(out);
    return _chance(0.4)
        ? (genome: mutate(child, 0.2).genome, label: 'Offspring, mutated')
        : (genome: child, label: 'Offspring');
  }
}
