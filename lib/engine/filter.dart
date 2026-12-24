import 'dart:math' as math;

import 'filters.g.dart';

/// How a parameter is stored, shown and randomized.
///
/// [deg] is shown in degrees and sent to the shader in radians. [hue] is 0..1
/// around the color wheel. [log] spreads small values across the slider.
enum ParamKind { number, log, whole, deg, hue, choice }

class ParamSpec {
  const ParamSpec(this.name, this.min, this.max, this.def, this.kind, [this.choices = const []]);

  final String name;
  final double min, max, def;
  final ParamKind kind;
  final List<String> choices;

  bool get isDiscrete => kind == ParamKind.whole || kind == ParamKind.choice;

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
        ParamKind.choice => choices[v.round().clamp(0, choices.length - 1)],
        ParamKind.whole => v.round().toString(),
        ParamKind.deg => '${v.round()}°',
        ParamKind.hue => '${(v * 360).round()}°',
        _ => v.toStringAsFixed(max - min < 0.2 ? 3 : 2),
      };
}

class FilterSpec {
  const FilterSpec(this.id, this.name, this.category, this.params,
      {this.blurParam, this.blurScale = 1, this.passes = 1, this.seeded = false});

  final String id, name, category;
  final List<ParamSpec> params;

  /// Which parameter gives the radius of the blurred copy the shader reads.
  final int? blurParam;
  final double blurScale;

  /// How many times the shader runs over its own output.
  final int passes;

  /// Whether the random seed changes what this filter draws.
  final bool seeded;

  bool get isGenerator => category == 'Generate';
}

final Map<String, FilterSpec> filterById = {for (final f in allFilters) f.id: f};
