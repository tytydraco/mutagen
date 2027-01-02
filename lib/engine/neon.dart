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
  final work = _Neon(job), clock = Stopwatch()..start();
  for (final _ in work.steps()) {
    if (clock.elapsedMilliseconds < 24) continue;
    await Future<void>.delayed(Duration.zero);
    clock.reset();
  }
  return work.out;
}

Uint8List _run(NeonJob job) {
  final work = _Neon(job);
  for (final _ in work.steps()) {}
  return work.out;
}

class _Neon {
  _Neon(this.job) : out = Uint8List(job.pixels.length) {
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

  final NeonJob job;
  final Uint8List out;

  late final double _gain, _split;

  /// The weights of the input going forward and back, and of earlier results.
  final _n = Float64List(5), _m = Float64List(5), _d = Float64List(5);
  final _startN = Float64List(5), _startM = Float64List(5);
  final _float = Float32List(1);

  static double _sum(Float64List v) => v[0] + v[1] + v[2] + v[3] + v[4];

  /// Works row by row, and can be left alone for a while after each.
  Iterable<void> steps() sync* {
    final (:pixels, :width, :height, radius: _, :intensity, scale: _) = job;
    final long = math.max(width, height);
    final line = Float32List(long), slope = Float32List(long), there = Float32List(long), back = Float32List(long);
    final down = Float32List(width * height);
    final strength = 1 + 9 * intensity;
    for (var c = 0; c < 3; c++) {
      for (var x = 0; x < width; x++) {
        for (var y = 0, i = x * 4 + c; y < height; y++, i += width * 4) {
          line[y] = pixels[i] / 255;
        }
        _slope(line, height, slope, there, back);
        for (var y = 0, i = x; y < height; y++, i += width) {
          down[i] = slope[y];
        }
        yield null;
      }
      for (var y = 0; y < height; y++) {
        final row = y * width;
        for (var x = 0, i = row * 4 + c; x < width; x++, i += 4) {
          line[x] = pixels[i] / 255;
        }
        _slope(line, width, slope, there, back);
        for (var x = 0, i = row * 4 + c; x < width; x++, i += 4) {
          final h = slope[x], v = down[row + x];
          final e = math.sqrt(h * h + v * v) * strength;
          out[i] = e >= 1 ? 255 : (e > 0 ? (e * 255 + 0.5).floor() : 0);
        }
        yield null;
      }
    }
    for (var i = 3; i < out.length; i += 4) {
      out[i] = pixels[i];
    }
  }

  void _slope(Float32List line, int n, Float32List slope, Float32List there, Float32List back) {
    _pass(line, n, there, _n, _startN, 0, 1);
    _pass(line, n, back, _m, _startM, n - 1, -1);
    for (var i = 0; i < n; i++) {
      var s = there[i] + back[i];
      if (_split != 0) s *= _gain;
      // Only slopes one way count, which leaves the other side of a shape dark.
      slope[i] = s > 1 ? 1 : (s < 0 ? 0 : s);
    }
  }

  /// One recursive pass over [line], starting at [at] and going [by].
  void _pass(Float32List line, int n, Float32List to, Float64List w, Float64List start, int at, int by) {
    final w0 = w[0], w1 = w[1], w2 = w[2], w3 = w[3], w4 = w[4];
    final d1 = _d[1], d2 = _d[2], d3 = _d[3], d4 = _d[4];
    final f = _float, split = _split;
    double round(double v) {
      if (split == 0) {
        f[0] = v;
        return f[0];
      }
      final t = v * split;
      return t - (t - v);
    }

    final first = line[at];
    for (var i = 0; i < n && i < 4; i++) {
      var v = round(w0 * line[at + by * i]);
      for (var j = 1; j <= i; j++) {
        v = round(v + (w[j] * line[at + by * (i - j)] - _d[j] * to[at + by * (i - j)]));
      }
      for (var j = i + 1; j < 5; j++) {
        v = round(v + start[j] * first);
      }
      to[at + by * i] = v;
    }
    if (n < 5) return;
    var i = at + by * 4;
    var s1 = line[i - by], s2 = line[i - 2 * by], s3 = line[i - 3 * by], s4 = line[i - 4 * by];
    var v1 = to[i - by], v2 = to[i - 2 * by], v3 = to[i - 3 * by], v4 = to[i - 4 * by];
    for (var left = n - 4; left > 0; left--, i += by) {
      final s = line[i];
      var v = round(w0 * s);
      v = round(v + (w1 * s1 - d1 * v1));
      v = round(v + (w2 * s2 - d2 * v2));
      v = round(v + (w3 * s3 - d3 * v3));
      v = round(v + (w4 * s4 - d4 * v4));
      to[i] = v;
      s4 = s3;
      s3 = s2;
      s2 = s1;
      s1 = s;
      v4 = v3;
      v3 = v2;
      v2 = v1;
      v1 = v;
    }
  }
}
