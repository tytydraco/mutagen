import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Everything one run needs, in a form that can go to another isolate.
typedef NeonJob = ({Uint8List pixels, int width, int height, double radius, double intensity, double scale});

/// The Neon edge detection of GIMP, down to its rounding errors.
///
/// It takes the slope of a blurred picture with Deriche's recursive filter
/// ("Recursively Implementing the Gaussian and its Derivatives", 1993), where
/// every pixel builds on the results for the four before it. GIMP keeps those
/// as 32-bit floats. That is plenty at a normal radius, but the larger the
/// radius, the more each rounding error grows along the row, until nothing but
/// streaks is left. So the order of the steps and where they round matter here.
///
/// A shader can't work along a row like this, so it runs on the processor.
/// Takes and returns straight-alpha RGBA. Transparency stays as it is.
Future<Uint8List> neon(NeonJob job) async {
  if (!kIsWeb) return compute(_run, job);
  // The web has one thread, which has to keep up with the screen too.
  final clock = Stopwatch()..start();
  final out = Uint8List.fromList(job.pixels);
  for (var c = 0; c < 3; c++) {
    final work = _Neon(job, c);
    for (final _ in work.steps()) {
      if (clock.elapsedMilliseconds < 12) continue;
      await Future<void>.delayed(Duration.zero);
      clock.reset();
    }
    work.writeTo(out);
  }
  return out;
}

/// Where sharing the work is worth it, and where three copies fit in memory.
const _worthSharing = 400000, _tooBigToShare = 6000000;

Future<Uint8List> _run(NeonJob job) async {
  final size = job.width * job.height, out = Uint8List.fromList(job.pixels);
  final share = size >= _worthSharing && size <= _tooBigToShare;
  final others = [if (share) for (final c in [1, 2]) compute(_channel, (job, c))];
  for (var c = 0; c < (share ? 1 : 3); c++) {
    _channel((job, c)).writeTo(out);
  }
  for (final work in others) {
    (await work).writeTo(out);
  }
  return out;
}

_Neon _channel((NeonJob, int) part) {
  final work = _Neon(part.$1, part.$2);
  for (final _ in work.steps()) {}
  return work;
}

/// The work for one color channel, which doesn't depend on the others.
class _Neon {
  _Neon(NeonJob job, this.channel)
      : width = job.width,
        height = job.height,
        _pixels = job.pixels,
        _strength = 1 + 9 * job.intensity,
        _out = Uint8List(job.width * job.height) {
    final k = job.scale;
    // GIMP measures the radius to where the blur has faded to 1 of 255.
    final sigma = math.max((job.radius + 1) * k, 1) / math.sqrt(2 * math.log(255));
    // The slope of a blur grows with its size in pixels.
    _gain = 1 / k;
    // Errors grow with the fourth power of the radius. A smaller copy has a
    // smaller radius, so it rounds more coarsely to look the same.
    _split = k == 1 ? 0 : math.pow(2, 53 - (24 + 4 * math.log(k) / math.ln2).clamp(4, 50)).toDouble() + 1;

    const a0 = 0.6472, a1 = 4.531, b0 = 1.527, b1 = 1.516;
    const c0 = -0.6494, c1 = -0.9557, w0 = 0.6719, w1 = 2.072;
    final cos0 = math.cos(w0 / sigma), sin0 = math.sin(w0 / sigma);
    final cos1 = math.cos(w1 / sigma), sin1 = math.sin(w1 / sigma);
    final e0 = b0 / sigma, e1 = b1 / sigma;
    _n[0] = a0 + c0;
    _n[1] = math.exp(-e1) * (c1 * sin1 - (c0 + 2 * a0) * cos1) + math.exp(-e0) * (a1 * sin0 - (2 * c0 + a0) * cos0);
    _n[2] = 2 * math.exp(-e0 - e1) * ((a0 + c0) * cos1 * cos0 - cos1 * a1 * sin0 - cos0 * c1 * sin1) +
        c0 * math.exp(-2 * e0) +
        a0 * math.exp(-2 * e1);
    _n[3] = math.exp(-e1 - 2 * e0) * (c1 * sin1 - cos1 * c0) + math.exp(-e0 - 2 * e1) * (a1 * sin0 - cos0 * a0);
    _d[1] = -2 * math.exp(-e1) * cos1 - 2 * math.exp(-e0) * cos0;
    _d[2] = 4 * cos1 * cos0 * math.exp(-e0 - e1) + math.exp(-2 * e1) + math.exp(-2 * e0);
    _d[3] = -2 * cos0 * math.exp(-e0 - 2 * e1) - 2 * cos1 * math.exp(-e1 - 2 * e0);
    _d[4] = math.exp(-2 * e0 - 2 * e1);
    for (var i = 1; i < 5; i++) {
      _m[i] = _d[i] * _n[0] - _n[i];
    }
    // What the pixels before the first one add, as if it went on forever.
    final sum = 1 + _sum(_d), p = _sum(_n) / sum, m = _sum(_m) / sum;
    for (var i = 0; i < 5; i++) {
      _startN[i] = _n[i] - _d[i] * p;
      _startM[i] = _m[i] - _d[i] * m;
    }
  }

  final int channel, width, height;
  final double _strength;
  final Uint8List _out;
  Uint8List? _pixels;

  late final double _gain, _split;

  /// The weights of the input going forward and back, and of earlier results.
  final _n = Float64List(5), _m = Float64List(5), _d = Float64List(5);
  final _startN = Float64List(5), _startM = Float64List(5);

  static double _sum(Float64List v) => v[0] + v[1] + v[2] + v[3] + v[4];

  void writeTo(Uint8List rgba) {
    for (var i = 0, to = channel; i < _out.length; i++, to += 4) {
      rgba[to] = _out[i];
    }
  }

  /// How many rows or columns go side by side. Each step along one has to wait
  /// for the step before, and the others fill that time.
  static const _lanes = 16;

  /// Can be left alone for a while after each step.
  Iterable<void> steps() sync* {
    final pixels = _pixels!, long = math.max(width, height) * _lanes;
    final line = Float32List(long), there = Float32List(long), back = Float32List(long);
    final down = Float32List(width * height);
    for (var x = 0; x < width; x += _lanes) {
      final count = math.min(_lanes, width - x);
      for (var y = 0; y < height; y++) {
        for (var l = 0, i = (y * width + x) * 4 + channel; l < count; l++, i += 4) {
          line[y * _lanes + l] = pixels[i] / 255;
        }
      }
      _slope(line, height, there, back);
      for (var y = 0; y < height; y++) {
        for (var l = 0, i = y * width + x; l < count; l++, i++) {
          down[i] = there[y * _lanes + l];
        }
      }
      yield null;
    }
    for (var y = 0; y < height; y += _lanes) {
      final count = math.min(_lanes, height - y);
      for (var l = 0; l < count; l++) {
        for (var x = 0, i = (y + l) * width * 4 + channel; x < width; x++, i += 4) {
          line[x * _lanes + l] = pixels[i] / 255;
        }
      }
      _slope(line, width, there, back);
      for (var l = 0; l < count; l++) {
        for (var x = 0, i = (y + l) * width; x < width; x++, i++) {
          final h = there[x * _lanes + l], v = down[i];
          final e = math.sqrt(h * h + v * v) * _strength;
          _out[i] = e >= 1 ? 255 : (e > 0 ? (e * 255 + 0.5).floor() : 0);
        }
      }
      yield null;
    }
    // Another isolate only has to send back the result.
    _pixels = null;
  }

  /// Leaves the slope along each lane of [line] in [there].
  void _slope(Float32List line, int n, Float32List there, Float32List back) {
    _pass(line, n, there, _n, _startN, 0, _lanes);
    _pass(line, n, back, _m, _startM, (n - 1) * _lanes, -_lanes);
    final exact = _split == 0;
    for (var i = 0; i < n * _lanes; i++) {
      there[i] += back[i];
      final s = exact ? there[i] : there[i] * _gain;
      // Only slopes one way count, which leaves the other side of a shape dark.
      there[i] = s > 1 ? 1 : (s < 0 ? 0 : s);
    }
  }

  /// One recursive pass over every lane, starting at [at] and going [by].
  void _pass(Float32List line, int n, Float32List to, Float64List w, Float64List start, int at, int by) {
    final w0 = w[0], w1 = w[1], w2 = w[2], w3 = w[3], w4 = w[4];
    final d1 = _d[1], d2 = _d[2], d3 = _d[3], d4 = _d[4];
    // Storing a number here rounds it to 32 bits.
    final f = Float32List(1);
    for (var l = at; l < at + _lanes; l++) {
      for (var i = 0; i < n && i < 4; i++) {
        final here = l + by * i;
        f[0] = w0 * line[here];
        for (var j = 1; j <= i; j++) {
          f[0] = f[0] + (w[j] * line[here - by * j] - _d[j] * to[here - by * j]);
        }
        for (var j = i + 1; j < 5; j++) {
          f[0] = f[0] + start[j] * line[l];
        }
        to[here] = f[0];
      }
    }
    final split = _split;
    for (var i = 4; i < n; i++) {
      final first = at + by * i;
      if (split == 0) {
        for (var c = first; c < first + _lanes; c++) {
          final c1 = c - by, c2 = c1 - by, c3 = c2 - by, c4 = c3 - by;
          f[0] = w0 * line[c];
          f[0] = f[0] + (w1 * line[c1] - d1 * to[c1]);
          f[0] = f[0] + (w2 * line[c2] - d2 * to[c2]);
          f[0] = f[0] + (w3 * line[c3] - d3 * to[c3]);
          to[c] = f[0] + (w4 * line[c4] - d4 * to[c4]);
        }
      } else {
        // Nothing to match here, so rounding once is enough.
        for (var c = first; c < first + _lanes; c++) {
          final c1 = c - by, c2 = c1 - by, c3 = c2 - by, c4 = c3 - by;
          final v = w0 * line[c] +
              (w1 * line[c1] - d1 * to[c1]) +
              (w2 * line[c2] - d2 * to[c2]) +
              (w3 * line[c3] - d3 * to[c3]) +
              (w4 * line[c4] - d4 * to[c4]);
          final t = v * split;
          to[c] = t - (t - v);
        }
      }
    }
  }
}
