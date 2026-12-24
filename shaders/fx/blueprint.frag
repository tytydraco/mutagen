//@ Blueprint | Stylize
//@p Line detail | 0.001 0.01 0.0025 | log | 0.001 0.1
//@p Line strength | 1 10 4 | number | 0.25 100
//@p Grid size | 0.02 0.3 0.08 | number | 0.002 0.6
//@p Grid strength | 0 1 0.35 | number | 0 10
//@p Hue | 0 1 0.6 | hue
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 d = L(vec2(max(p0, 1.0 / R())));
  float x = lum(src(uv + vec2(d.x, 0)).rgb) - lum(src(uv - vec2(d.x, 0)).rgb), y = lum(src(uv + vec2(0, d.y)).rgb) - lum(src(uv - vec2(0, d.y)).rgb);
  float e = sat1(length(vec2(x, y)) * p1 - 0.12); vec2 g = abs(fract(C(uv) / p2) - 0.5), h = abs(fract(C(uv) / p2 * 0.2) - 0.5); float w = 1.2 / (p2 * R());
  float k = max(smoothstep(0.5 - w, 0.5, max(g.x, g.y)) * 0.5, smoothstep(0.5 - w * 0.3, 0.5, max(h.x, h.y))) * p3;
  return vec4(mix(hsv(vec3(p4, 0.82, 0.5)) * (0.85 + 0.3 * lum(c.rgb)), vec3(0.93, 0.97, 1.0), max(e, k)), c.a);
}
