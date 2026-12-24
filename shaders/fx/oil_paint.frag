//@ Oil paint | Stylize
//@p Brush size | 0.003 0.035 0.012 | number | 0.003 0.35
//@p Saturation | 0.5 2 1.2 | number | 0.05 20
//@p Canvas relief | 0 1 0.2 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 s = L(vec2(p0)) / 4.0; vec3 best = vec3(0.0); float bv = 1e9;
  for (int q = 0; q < 4; q++) {
    vec2 g = vec2(q == 0 || q == 2 ? -1.0 : 1.0, q < 2 ? -1.0 : 1.0);
    vec3 m = vec3(0.0), v = vec3(0.0);
    for (int y = 0; y < 5; y++) for (int x = 0; x < 5; x++) {
      vec3 c = src(uv + g * s * vec2(float(x), float(y))).rgb; m += c; v += c * c;
    }
    m /= 25.0; v = abs(v / 25.0 - m * m); float t = v.r + v.g + v.b;
    if (t < bv) { bv = t; best = m; }
  }
  best = mix(vec3(lum(best)), best, p1);
  vec2 w = C(uv) * 420.0;
  best *= 1.0 + (noise(vec2(w.x, w.y * 0.25)) + noise(vec2(w.x * 0.25, w.y)) - 1.0) * p2 * 0.5;
  return vec4(best, src(uv).a);
}
