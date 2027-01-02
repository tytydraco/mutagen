//@ Disintegrate | Distort
//@p Amount | 0 1 0.6
//@p Direction | 0 360 0 | deg
//@p Spread | 0.05 1.2 0.55 | number | 0.005 2.4
//@p Piece size | 0.005 0.06 0.016 | log | 0.002 0.2
//@p Gaps | EDECE6 | color
//@p Gaps are | 0 1 0 | choice: Colored, See-through
#version 460 core
#include "lib.glsl"

// Fragments of 32 sizes, the smaller ones further from where they came loose.
vec4 fx(vec2 uv) {
  vec2 c = rot(-p1) * C(uv); float from = mix(0.75, -0.75, p0);
  vec4 o = src(uv), gap = vec4(rgb(p4), p5 > 0.5 ? 0.0 : o.a);
  float e = smoothstep(from, from + 0.65, c.x + (fbm(c * 5.0 + seed2()) - 0.5) * 0.5);
  if (hash(floor(c / p3 * 0.75 + 300.0) + SEED) < e * 1.5) o = gap;
  for (int i = 0; i < 32; i++) {
    float f = float(i), t = (f + 1.0) / 32.0, s = p3 * 2.4 / (1.0 + f * 0.13);
    vec2 g = c / s + f * 13.7, id = floor(g), h = hash2(id + f * 3.1 + SEED);
    vec2 at = (id + 0.5 - f * 13.7) * s - vec2(t, (h.y - 0.5) * 0.6 * t - t * 0.2) * p2;
    if (at.x < from || h.x > smoothstep(from - 0.05, from + 0.6, at.x) * 0.34 * (1.15 - t)) continue;
    vec2 l = rot(h.y * 9.0) * (g - id - 0.5);
    if (max(abs(l.x), abs(l.x * 0.5 + l.y * 0.87)) < 0.34 * (1.1 - t * 0.6) * (0.4 + h.y)) o = src(U(rot(p1) * at));
  }
  return o;
}
