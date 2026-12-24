//@ Contour terrain | Generate
//@p Scale | 0.5 8 2 | log | 0.05 80
//@p Levels | 3 30 12 | int | 3 300
//@p Palette | 0 9 3 | palette
//@p Line strength | 0 1 0.5 | number | 0 10
//@p Relief | 0 1 0.5 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * p0 + seed2(); float e = 0.01, h = fbm(p), s = (fbm(p + e) - h) / e, l = h * p1 * 1.3, f = fract(l);
  float g = length(vec2(fbm(p + vec2(e, 0)) - h, fbm(p + vec2(0, e)) - h)) / e * p1 * 1.3 * p0 / R();
  vec3 v = palette(p2, floor(l) / p1) * (1.0 + s * p4 * 0.35);
  return vec4(v * (1.0 - p3 * smoothstep(1.8, 0.6, min(f, 1.0 - f) / max(g, 0.001))), src(uv).a);
}
