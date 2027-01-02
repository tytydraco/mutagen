import 'dart:math' as math;

import 'filters.g.dart';

/// How a parameter is stored, shown and randomized.
///
/// [deg] is shown in degrees and sent to the shader in radians. [hue] is 0..1
/// around the color wheel. [palette] is a [choice] among color palettes, one of
/// which the user makes. [color] is an exact one, as 0xRRGGBB. [log] spreads small values across the slider.
enum ParamKind { number, log, whole, deg, hue, choice, palette, color }

/// One color of a palette: its place from 0 to 1, and ARGB.
typedef ColorStop = (double, int);

class ParamSpec {
  const ParamSpec(this.name, this.min, this.max, this.def, this.kind, {this.choices = const [], this.reach});

  final String name;
  final double min, max, def;
  final ParamKind kind;
  final List<String> choices;

  /// The furthest that [stretched] can take the range, or null if it is final.
  final (double, double)? reach;

  double get lowest => reach?.$1 ?? min;
  double get highest => reach?.$2 ?? max;

  bool isUsual(double v) => v >= min - 1e-9 && v <= max + 1e-9;

  /// The same setting with a range [k] times as wide, as far as it can go. A
  /// value never changes sign: a range that starts above zero gets closer to it.
  ParamSpec stretched(double k) => reach == null || k == 1
      ? this
      : ParamSpec(name, math.max(lowest, min < 0 ? min * k : min / k), math.min(highest, max * k), def, kind,
          reach: reach);

  bool get isChoice => kind == ParamKind.choice || kind == ParamKind.palette;
  bool get isDiscrete => kind == ParamKind.whole || kind == ParamKind.color || isChoice;

  /// Whether the two ends of the range are the same place.
  bool get wraps => kind == ParamKind.hue || (kind == ParamKind.deg && max - min == 360);

  double toSlider(double v) => kind == ParamKind.log
      ? math.log(v / min) / math.log(max / min)
      : (v - min) / (max - min);

  double fromSlider(double t) {
    t = t.clamp(0.0, 1.0);
    final v = kind == ParamKind.log ? min * math.pow(max / min, t) : min + (max - min) * t;
    return isDiscrete ? v.roundToDouble() : v.toDouble();
  }

  double toShader(double v) => kind == ParamKind.deg ? v * math.pi / 180 : v;

  String format(double v) => switch (kind) {
        ParamKind.choice || ParamKind.palette => choices[v.round().clamp(0, choices.length - 1)],
        ParamKind.whole => v.round().toString(),
        ParamKind.color => '#${v.round().toRadixString(16).padLeft(6, '0').toUpperCase()}',
        ParamKind.deg => '${v.round()}°',
        ParamKind.hue => '${(v * 360).round()}°',
        _ => v.toStringAsFixed(max - min < 0.2 ? 3 : 2),
      };
}

class FilterSpec {
  const FilterSpec(this.id, this.name, this.category, this.params,
      {this.blurParam, this.blurScale = 1, this.passes = 1, this.seeded = false, this.isLayer = false, this.onProcessor = false});

  final String id, name, category;
  final List<ParamSpec> params;

  /// Which parameter gives the radius of the blurred copy the shader reads.
  final int? blurParam;
  final double blurScale;

  /// How many times the shader runs over its own output.
  final int passes;

  /// Whether the random seed changes what this filter draws.
  final bool seeded;

  /// Whether it is laid over what is below it, which shows through around it.
  final bool isLayer;

  /// Whether the processor does the work and not the shader. What it makes of a
  /// smaller picture is alike, but not the same.
  final bool onProcessor;

  bool get isGenerator => category == 'Generate';
}

final Map<String, FilterSpec> filterById = {for (final f in allFilters) f.id: f};
