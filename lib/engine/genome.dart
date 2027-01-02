import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart';

import 'blend.dart';
import 'filter.dart';
import 'filters.g.dart';
import 'layer_image.dart';

/// How many colors a custom palette can have.
const minStops = 2, maxStops = 8;

/// How many filters the picture can have, and each group.
const maxFilters = 24;

/// The size of the pattern that limits where a filter shows.
const maskScaleSpec = ParamSpec('Scale', 0.5, 20, 4, ParamKind.number, reach: (0.1, 200));

/// Stand in for a filter in the two other kinds of [Gene].
const _groupSpec = FilterSpec('group', 'Group', 'Group', []);

/// A picture as a layer, and how it is placed. The last four settings are the
/// part of it to use, as [Gene.crop].
const imageSpec = FilterSpec('image', 'Image', 'Generate', [
  ParamSpec('Fit', 0, 3, 1, ParamKind.choice, choices: ['Fit inside', 'Fill and crop', 'Stretch', 'Actual pixels']),
  ParamSpec('Size', 0.05, 4, 1, ParamKind.log, reach: (0.01, 20)),
  ParamSpec('Center X', -0.25, 1.25, 0.5, ParamKind.number),
  ParamSpec('Center Y', -0.25, 1.25, 0.5, ParamKind.number),
  ParamSpec('Rotation', 0, 360, 0, ParamKind.deg),
  ParamSpec('Mirror', 0, 3, 0, ParamKind.choice, choices: ['None', 'Left to right', 'Top to bottom', 'Both']),
  ParamSpec('Crop left', 0, 1, 0, ParamKind.number),
  ParamSpec('Crop top', 0, 1, 0, ParamKind.number),
  ParamSpec('Crop right', 0, 1, 1, ParamKind.number),
  ParamSpec('Crop bottom', 0, 1, 1, ParamKind.number),
], isLayer: true);

/// Which of the settings of an [imageSpec] come first of the crop.
const imageCrop = 6;

FilterSpec? _specOf(Object? id) => switch (id) {
      'group' => _groupSpec,
      'image' => imageSpec,
      _ => filterById[id],
    };

/// Filters that are now part of another one, and how their settings translate,
/// so that pictures saved with them look the same.
final _merged = <String, (String, List<double>, List<double> Function(List<double> v))>{
  'gen_solid': ('flat_color', const [0.95, 0.7, 0.9], (v) => [_hsv(v[0], v[1], v[2])]),
  'channel_blur': ('gaussian_blur', const [0.02, 1, 0, 0.5], (v) => [v[0], v[1], v[2], v[3], 0]),
  'brightness_to_clear': (
    'color_to_clear',
    const [1, 0.6, 0.3, 1],
    (v) => [0xFFE3A3, 0.3, v[2], 0.5, v[0] < 0.5 ? 1 : 0, 1, v[1], v[3]],
  ),
};

/// The same as hsv() in lib.glsl, as 0xRRGGBB.
double _hsv(double h, double s, double v) {
  var out = 0;
  for (final shift in const [1.0, 2 / 3, 1 / 3]) {
    final k = (((h + shift) % 1 * 6 - 3).abs() - 1).clamp(0.0, 1.0);
    out = out << 8 | (v * (1 + (k - 1) * s) * 255).round().clamp(0, 255);
  }
  return out.toDouble();
}

/// One filter with its settings, and how its result blends over its input. In
/// place of a filter it can have a [group] of them, or an [image].
@immutable
class Gene {
  Gene({
    required this.filterId,
    List<double>? values,
    this.seed = 1,
    this.opacity = 1,
    this.blend = BlendKind.normal,
    this.mask = MaskKind.none,
    this.maskPosition = 0.5,
    this.maskSoftness = 0.15,
    this.maskScale = 4,
    this.maskAngle = 0,
    this.maskInvert = false,
    this.affects = AffectKind.all,
    this.fromOriginal = false,
    this.includesBehind = false,
    this.fills = false,
    this.enabled = true,
    this.colors,
    this.group,
    this.image,
    this.name,
    int? id,
  })  : assert((filterId == 'group') == (group != null) && (filterId == 'image') == (image != null)),
        id = group == null ? 0 : id ?? _nextId++,
        values = List.unmodifiable(values ?? [for (final p in _specOf(filterId)!.params) p.def]);

  Gene.group(Genome this.group, {this.name, this.includesBehind = false})
      : filterId = 'group',
        id = _nextId++,
        values = const [],
        seed = 1,
        opacity = 1,
        blend = BlendKind.normal,
        mask = MaskKind.none,
        maskPosition = 0.5,
        maskSoftness = 0.15,
        maskScale = 4,
        maskAngle = 0,
        maskInvert = false,
        affects = AffectKind.all,
        fromOriginal = false,
        fills = false,
        enabled = true,
        colors = null,
        image = null;

  static int _nextId = 1;

  /// Tells groups apart however they are changed or moved. Zero for the rest.
  final int id;
  final Genome? group;
  final LayerImage? image;

  /// What the user calls it, if anything.
  final String? name;

  String get title => name ?? spec.name;

  /// Whether it is laid over what is below it like a sheet of its own, instead
  /// of changing it.
  bool get isLayer => spec.isLayer || (group != null && group!.start != Start.below);

  /// Whether it shows something even with nothing below it.
  bool get _draws => isLayer || spec.isGenerator || fromOriginal || (group?.active.any((g) => g._draws) ?? false);

  /// Whether nothing but [group], [image] or the filter's settings decides how
  /// it looks.
  bool get isPlain =>
      opacity == 1 && blend == BlendKind.normal && mask == MaskKind.none && affects == AffectKind.all;

  /// The same without its own blend mode, opacity or area.
  Gene get plain => copyWith(
      opacity: 1,
      blend: BlendKind.normal,
      mask: MaskKind.none,
      affects: AffectKind.all,
      includesBehind: false,
      enabled: true);

  /// The same with the blend mode, opacity and area of [o].
  Gene _lookingLike(Gene o) => copyWith(
      opacity: o.opacity,
      blend: o.blend,
      mask: o.mask,
      maskPosition: o.maskPosition,
      maskSoftness: o.maskSoftness,
      maskScale: o.maskScale,
      maskAngle: o.maskAngle,
      maskInvert: o.maskInvert,
      affects: o.affects,
      includesBehind: o.includesBehind,
      enabled: o.enabled);

  /// A copy that can live beside this one.
  Gene duplicated() {
    final g = group;
    return g == null
        ? copyWith()
        : copyWith(id: _nextId++, group: g.copyWith(genes: [for (final x in g.genes) x.duplicated()]));
  }

  final String filterId;
  final List<double> values;
  final double seed, opacity;
  final BlendKind blend;
  final MaskKind mask;
  final double maskPosition, maskSoftness, maskScale, maskAngle;
  final AffectKind affects;
  final bool maskInvert, enabled;

  /// The user's own palette, first to last. Kept while another one is in use.
  final List<ColorStop>? colors;

  /// Whether the filter reads the untouched picture instead of the result so
  /// far. Its output still blends over the result so far, like a new layer.
  final bool fromOriginal;

  /// Whether a filter in front of the picture also changes the layers behind
  /// it, instead of leaving them to show through.
  final bool includesBehind;

  /// Whether a generator covers the whole canvas, instead of keeping the shape
  /// of what is below it.
  final bool fills;

  FilterSpec get spec => _specOf(filterId)!;

  /// The part of the [image] to use, in fractions of it.
  Rect get crop => Rect.fromLTRB(values[imageCrop], values[imageCrop + 1], values[imageCrop + 2], values[imageCrop + 3]);
  Gene withCrop(Rect r) =>
      copyWith(values: [...values.take(imageCrop), r.left, r.top, r.right, r.bottom]);

  /// The colors of the palette in use, for filters that have one.
  List<ColorStop> get stops {
    final i = spec.params.indexWhere((p) => p.kind == ParamKind.palette);
    final id = i < 0 ? 0 : values[i].round();
    return id == customPalette ? colors ?? paletteStops.first : paletteStops[id];
  }

  Gene copyWith({
    List<double>? values,
    double? seed,
    double? opacity,
    BlendKind? blend,
    MaskKind? mask,
    double? maskPosition,
    double? maskSoftness,
    double? maskScale,
    double? maskAngle,
    bool? maskInvert,
    AffectKind? affects,
    bool? fromOriginal,
    bool? includesBehind,
    bool? fills,
    bool? enabled,
    List<ColorStop>? colors,
    Genome? group,
    LayerImage? image,
    String? name,
    int? id,
  }) =>
      Gene(
        filterId: filterId,
        values: values ?? this.values,
        seed: seed ?? this.seed,
        opacity: opacity ?? this.opacity,
        blend: blend ?? this.blend,
        mask: mask ?? this.mask,
        maskPosition: maskPosition ?? this.maskPosition,
        maskSoftness: maskSoftness ?? this.maskSoftness,
        maskScale: maskScale ?? this.maskScale,
        maskAngle: maskAngle ?? this.maskAngle,
        maskInvert: maskInvert ?? this.maskInvert,
        affects: affects ?? this.affects,
        fromOriginal: fromOriginal ?? this.fromOriginal,
        includesBehind: includesBehind ?? this.includesBehind,
        fills: fills ?? this.fills,
        enabled: enabled ?? this.enabled,
        colors: colors ?? this.colors,
        group: group ?? this.group,
        image: image ?? this.image,
        name: name ?? this.name,
        id: id ?? this.id,
      );

  /// The same filter, used the same way, with settings drawn around its
  /// defaults and within their usual range.
  Gene randomized(math.Random rng) {
    double pick(ParamSpec p, double now) {
      if (p.kind == ParamKind.palette) {
        // The user's own colors stay, and aren't stumbled upon either.
        return now == customPalette ? now : rng.nextInt(customPalette).toDouble();
      }
      if (p.isDiscrete || p.wraps || rng.nextDouble() < 0.3) return p.fromSlider(rng.nextDouble());
      // Three dice make a value near the default likelier than one far away.
      final off = rng.nextDouble() + rng.nextDouble() + rng.nextDouble() - 1.5;
      return p.fromSlider(p.toSlider(p.def) + off * 0.4);
    }

    return copyWith(values: [for (final (i, p) in spec.params.indexed) pick(p, values[i])], seed: rng.nextInt(1000).toDouble());
  }

  /// Sets one setting. Choosing a palette also turns palettes on, in filters
  /// that can take their colors from elsewhere, and going to the custom one for
  /// the first time starts from the colors that were in use.
  Gene withValue(int i, double v) {
    final next = [...values]..[i] = v;
    if (spec.params[i].kind != ParamKind.palette) return copyWith(values: next);
    for (final (k, p) in spec.params.indexed) {
      final on = p.kind == ParamKind.choice ? p.choices.indexOf('Palette') : -1;
      if (on >= 0) next[k] = on.toDouble();
      if (p.name == 'Colored' && next[k] == 0) next[k] = 1;
    }
    return copyWith(values: next, colors: v == customPalette ? colors ?? stops : null);
  }

  Map<String, Object?> toJson() => {
        'f': filterId,
        'v': values,
        's': seed,
        'o': opacity,
        'b': blend.name,
        if (mask != MaskKind.none) ...{
          'm': mask.name,
          'mp': maskPosition,
          'ms': maskSoftness,
          'mc': maskScale,
          'ma': maskAngle,
          'mi': maskInvert,
        },
        if (affects != AffectKind.all) 'a': affects.name,
        if (fromOriginal) 'src': true,
        if (includesBehind) 'all': true,
        if (fills) 'fill': true,
        if (!enabled) 'off': true,
        if (colors case final c?) 'k': [for (final (at, color) in c) [at, color]],
        if (name != null) 'n': name,
        if (group case final g?) ...{'id': id, 'start': g.start.name, 'g': g.toJson()},
        if (image case final i?) 'file': i.id,
      };

  static List<ColorStop>? _colorsFrom(Object? j) {
    if (j is! List || j.length < minStops || j.length > maxStops) return null;
    return [
      for (final s in j)
        if (s case [final num at, final num color]) (at.toDouble().clamp(0.0, 1.0), color.toInt() | 0xFF000000)
        else (0.0, 0xFF000000),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
  }

  /// Returns null when the filter no longer exists, or the file isn't one of
  /// [images]. Values are matched by
  /// position; missing ones get their default, and none goes past its furthest limit.
  static Gene? fromJson(Map<String, dynamic> j, [Map<String, LayerImage> images = const {}]) {
    final old = _merged[j['f']], spec = _specOf(old?.$1 ?? j['f']);
    final image = spec == imageSpec ? images[j['file']] : null;
    if (spec == null || (spec == imageSpec && image == null)) return null;
    final id = (j['id'] as num?)?.toInt();
    if (id != null) _nextId = math.max(_nextId, id + 1);
    var v = (j['v'] as List? ?? const []).cast<num>();
    if (old case (_, final defaults, final translate)) {
      v = translate([for (final (i, d) in defaults.indexed) i < v.length ? v[i].toDouble() : d]);
    }
    double n(String k, double d) => (j[k] as num?)?.toDouble() ?? d;
    return Gene(
      filterId: spec.id,
      values: [
        for (final (i, p) in spec.params.indexed)
          i < v.length ? v[i].toDouble().clamp(p.lowest, p.highest) : p.def,
      ],
      seed: n('s', 1),
      opacity: n('o', 1).clamp(0, 1),
      blend: BlendKind.values.asNameMap()[j['b']] ?? BlendKind.normal,
      mask: MaskKind.values.asNameMap()[j['m']] ?? MaskKind.none,
      maskPosition: n('mp', 0.5),
      maskSoftness: n('ms', 0.15),
      maskScale: n('mc', maskScaleSpec.def).clamp(maskScaleSpec.lowest, maskScaleSpec.highest),
      maskAngle: n('ma', 0),
      maskInvert: j['mi'] == true,
      affects: AffectKind.values.asNameMap()[j['a']] ?? AffectKind.all,
      fromOriginal: j['src'] == true,
      includesBehind: j['all'] == true,
      fills: j['fill'] == true,
      enabled: j['off'] != true,
      colors: _colorsFrom(j['k']),
      group: spec == _groupSpec
          ? Genome.fromJson(j['g'] as List? ?? const [], images, Start.values.asNameMap()[j['start']] ?? Start.empty)
          : null,
      image: image,
      name: j['n'] as String?,
      id: id,
    );
  }
}

/// What the filters of a [Genome] have to work on.
enum Start {
  /// Whatever is there already. For the whole picture, that is the picture.
  below,

  /// The untouched picture.
  picture,

  /// Nothing. The filters make up a layer of their own.
  empty,

  /// Like [below], where that is itself a layer being made. Only for previews.
  layer,
}

/// Everything done to the picture or in a group: filters in order, from back
/// to front. The first [behind] of them make up layers of their own behind the
/// picture, seen wherever it is see-through. The rest change the picture.
@immutable
class Genome {
  Genome([List<Gene> genes = const [], int behind = 0, this.start = Start.below])
      : genes = List.unmodifiable(genes),
        behind = start == Start.empty ? 0 : behind.clamp(0, genes.length);

  final List<Gene> genes;
  final int behind;
  final Start start;

  Genome copyWith({List<Gene>? genes, int? behind, Start? start}) =>
      Genome(genes ?? this.genes, behind ?? this.behind, start ?? this.start);

  static bool _isActive(Gene g) => g.enabled && g.opacity > 0;

  Iterable<Gene> get active => genes.where(_isActive);
  Iterable<Gene> get activeBehind => genes.take(behind).where(_isActive);
  Iterable<Gene> get activeInFront => genes.skip(behind).where(_isActive);

  /// Everything that takes drawing, inside groups too.
  Iterable<Gene> get deepActive => active.expand((g) => [g, ...?g.group?.deepActive]);

  /// Whether only a picture of the full size shows exactly what gets saved.
  bool get needsFullSize => deepActive.any((g) => g.spec.onProcessor);

  /// Whether everything up to the last slow filter is as in [other], so that what
  /// it made there is still good.
  bool hasSlowPartOf(Genome other) {
    final last = genes.lastIndexWhere((g) => g.enabled && Genome([g]).needsFullSize);
    if (other.genes.length <= last || other.behind != behind || other.start != start) return false;
    for (var i = 0; i <= last; i++) {
      if (!identical(genes[i], other.genes[i])) return false;
    }
    return true;
  }

  /// Every flattened layer, inside groups and hidden ones too.
  Iterable<LayerImage> get images => genes.expand((g) => [?g.image, ...?g.group?.images]);

  Genome replace(int i, Gene g) => copyWith(genes: [...genes]..[i] = g);
  Genome removeAt(int i) => copyWith(genes: [...genes]..removeAt(i), behind: i < behind ? behind - 1 : behind);
  Genome add(Gene g) => copyWith(genes: [...genes, g]);
  Genome duplicate(int i) => insertAfter(i, genes[i].duplicated());

  /// Puts [g] right in front of the filter at [i].
  Genome insertAfter(int i, Gene g) =>
      copyWith(genes: [...genes]..insert(i + 1, g), behind: i < behind ? behind + 1 : behind);

  /// The filters with null for the picture, or for what a group has instead,
  /// from back to front.
  List<Gene?> get layers =>
      start == Start.empty ? genes : [...genes.take(behind), null, ...genes.skip(behind)];

  /// Where in [genes] the filter at [at] in [layers] is.
  int indexOfLayer(int at) => start == Start.empty || at <= behind ? at : at - 1;

  /// Moves one of the [layers], which may be the picture.
  Genome moveLayer(int from, int to) {
    final l = [...layers];
    l.insert(to, l.removeAt(from));
    return copyWith(genes: [for (final g in l) ?g], behind: l.indexOf(null));
  }

  /// Whether the filter at [i] has nothing below it to change.
  bool isIdle(int i) =>
      (start == Start.empty || i < behind) && !genes.take(i + 1).any((g) => _isActive(g) && g._draws);

  // Groups.

  /// The way to a group: each list on it from the outside in, and where the
  /// next one is. Null if there is no such group.
  List<(Genome, int)>? wayTo(int id) {
    for (final (i, g) in genes.indexed) {
      if (g.group == null) continue;
      if (g.id == id) return [(this, i)];
      if (g.group!.wayTo(id) case final way?) return [(this, i), ...way];
    }
    return null;
  }

  /// Changes what is in a group, however deep it is.
  Genome withGroup(int id, Genome inside) {
    final way = wayTo(id);
    if (way == null) return this;
    var now = inside;
    for (final (list, i) in way.reversed) {
      now = list.replace(i, list.genes[i].copyWith(group: now));
    }
    return now;
  }

  /// Puts one filter in a group of its own, which looks the same. What draws
  /// something becomes a separate layer. What changes something still does.
  Genome wrap(int i) {
    final g = genes[i];
    final start = g.isLayer || g.spec.isGenerator ? Start.empty : Start.below;
    return replace(i, Gene.group(Genome([g.plain], 0, start), name: '${g.title} group')._lookingLike(g).copyWith(seed: g.seed));
  }

  /// Whether the group at [i] can be replaced by what is in it. One that
  /// starts from the picture would then change everything below it instead.
  bool canUngroup(int i) {
    final inside = genes[i].group;
    return inside != null &&
        inside.start != Start.picture &&
        genes.length - 1 + inside.genes.length <= maxFilters;
  }

  Genome ungroup(int i) {
    final g = genes[i];
    // Out of a layer of its own, a generator still covers the canvas.
    final inside = [
      for (final x in g.group!.genes)
        g.group!.start == Start.empty && x.spec.isGenerator ? x.copyWith(fills: true) : x,
    ];
    final out = inside.length == 1 && inside.single.isPlain
        ? [inside.single._lookingLike(g).copyWith(enabled: g.enabled && inside.single.enabled)]
        : [
            for (final x in inside)
              x.copyWith(enabled: g.enabled && x.enabled, includesBehind: g.includesBehind),
          ];
    return copyWith(
        genes: [...genes]..replaceRange(i, i + 1, out), behind: i < behind ? behind - 1 + out.length : behind);
  }

  /// Moves a filter to the front of the group at [group].
  Genome moveInto(int i, int group) {
    final to = genes[group];
    return replace(group, to.copyWith(group: to.group!.add(genes[i].copyWith(includesBehind: false)))).removeAt(i);
  }

  List<Object?> toJson() => [
        for (final (i, g) in genes.indexed) {...g.toJson(), if (i < behind) 'under': true},
      ];

  static Genome fromJson(List<dynamic> j,
      [Map<String, LayerImage> images = const {}, Start start = Start.below]) {
    final behind = <Gene>[], front = <Gene>[];
    for (final g in j) {
      final gene = Gene.fromJson((g as Map).cast<String, dynamic>(), images);
      if (gene != null) (g['under'] == true ? behind : front).add(gene);
    }
    return Genome([...behind, ...front], behind.length, start);
  }
}
