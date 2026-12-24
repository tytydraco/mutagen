//@ Edge detect | Stylize
//@p Thickness | 0.001 0.02 0.003 | log
//@p Strength | 0.5 8 2.5 | number | 0.05 80
//@p Style | 0 3 0 | choice: Color on black, White on black, Black on white, Signed
//@p Cutoff | 0 0.6 0.08
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 d = L(vec2(max(p0, 1.0 / R()))); vec4 c = src(uv);
  vec3 a = src(uv + d * vec2(-1, -1)).rgb, b = src(uv + d * vec2(0, -1)).rgb, e = src(uv + d * vec2(1, -1)).rgb;
  vec3 f = src(uv + d * vec2(-1, 0)).rgb, g = src(uv + d * vec2(1, 0)).rgb;
  vec3 h = src(uv + d * vec2(-1, 1)).rgb, i = src(uv + d * vec2(0, 1)).rgb, j = src(uv + d).rgb;
  vec3 x = (e + 2.0 * g + j - a - 2.0 * f - h) / 4.0, y = (h + 2.0 * i + j - a - 2.0 * b - e) / 4.0;
  if (p2 > 2.5) return vec4(0.5 + x * p1 * 0.5, c.a);
  vec3 m = max(sqrt(x * x + y * y) - p3 * 0.3, 0.0) * p1;
  float l = sat1(max(m.r, max(m.g, m.b)));
  return vec4(p2 < 0.5 ? m : vec3(p2 < 1.5 ? l : 1.0 - l), c.a);
}
