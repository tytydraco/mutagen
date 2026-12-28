//@ Wind | Distort
//@p Style | 0 1 0 | choice: Wind, Blast
//@p Strength | 0.01 0.6 0.25 | log | 0.002 4
//@p Direction | 0 360 0 | deg
//@p Threshold | 0 0.5 0.06
//@p Edge affected | 0 2 1 | choice: Both, Leading, Trailing
//@p Streak width | 0.0005 0.03 0.0015 | log | 0.0002 0.3
//@p Variation | 0 1 1
#version 460 core
#include "lib.glsl"

float drop(vec4 a, vec4 b) {
  vec4 d = vec4(a.rgb * a.a, a.a) - vec4(b.rgb * b.a, b.a);
  if (p4 < 0.5) d = abs(d);
  if (p4 > 1.5) d = -d;
  return max((d.r + d.g + d.b) / 3.0, (d.r + d.g + d.b + d.a) / 4.0);
}
// Looks into the wind for edges whose streaks reach this far. The leading edge
// is where something bright ends, so light blows off it.
vec4 fx(vec2 uv) {
  vec4 c = src(uv), o = c; float best = 0.0;
  float wide = max(p5, 1.0 / R()), n = p1 / 64.0, gap = max(n * 1.5, 3.0 / R());
  vec2 q = rot(-p2) * C(uv); float row = floor(q.y / wide);
  // A streak is one color across, taken from its middle.
  q.y = (row + 0.5) * wide;
  // Looking at the same places from everywhere along a row keeps streaks whole.
  float from = floor(q.x / n) * n - q.x;
  for (int i = -1; i < 64; i++) {
    float k = float(i) * n - from; vec2 at = U(rot(p2) * (q - vec2(k + gap, 0.0)));
    if (at.x > 0.0 && at.x < 1.0 && at.y > 0.0 && at.y < 1.0) {
      vec4 a = src(at), b = src(U(rot(p2) * (q - vec2(k, 0.0))));
      if (drop(a, b) > p3) {
        // Past the soft pixels of the edge itself, if the color goes on there.
        vec4 deep = src(U(rot(p2) * (q - vec2(k + gap + 2.5 / R(), 0.0))));
        if (drop(deep, b) > drop(a, b)) a = deep;
        vec2 h = hash2(vec2(row, floor((q.x - k) * 12.0)) + seed2());
        // Most gusts are short and some are long. Blasts come in four lengths.
        float reach = p0 < 0.5 ? h.x * (h.y < 0.34 ? 1.0 : 0.3) : floor(h.x * 4.0 + 1.0) * 0.25;
        float t = max(k, 0.0) / (p1 * mix(1.0, reach, p6) + 0.0001);
        float w = p0 < 0.5 ? 0.9 * (1.0 - t) * (1.0 - t) : 1.0;
        // Of several gusts the strongest shows, and of blasts the first to start.
        if (t < 1.0 && (w > best || p0 > 0.5)) { best = w; o = mix(c, a, w); }
      }
    }
  }
  return o;
}
