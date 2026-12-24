//@ Crystal facets | Distort
//@p Facets | 2 40 9 | log | 0.2 400
//@p Refraction | 0 1 0.35 | number | 0 10
//@p Facet light | 0 1 0.3 | number | 0 10
//@p Spin | 0 1 0 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), q = p * p0 + 50.0, b = vec2(0.0), id = vec2(0.0); float m = 9.0;
  for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
    vec2 i = floor(q) + vec2(float(x), float(y)), s = i + hash2(i + SEED), d = q - s;
    float l = dot(d, d);
    if (l < m) { m = l; b = d; id = i; }
  }
  vec2 h = hash2(id + SEED + 7.0) - 0.5;
  vec2 c0 = p - b / p0;
  vec4 c = src(U(c0 + rot(h.x * TAU * p3) * b / p0 + h * p1));
  return vec4(c.rgb * (1.0 + h.y * 2.0 * p2), c.a);
}
