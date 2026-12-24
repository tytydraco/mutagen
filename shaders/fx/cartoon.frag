//@ Cartoon | Stylize
//@p Outline size | 0.001 0.012 0.003 | log | 0.00025 0.12
//@p Outline strength | 0 6 3 | number | 0 60
//@p Color steps | 2 12 5 | int | 2 120
//@p Saturation | 0.5 2.5 1.5 | number | 0.05 5
//@p Smoothing | 0.001 0.03 0.006 | number | 0.001 0.3
//@blur 4 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 h = toHsv(blr(uv).rgb);
  h.z = (floor(h.z * p2) + smoothstep(0.4, 0.6, fract(h.z * p2))) / p2; h.y = sat1(h.y * p3);
  vec2 d = L(vec2(p0 + 1.0 / R()));
  float e = abs(lum(src(uv + d).rgb) - lum(src(uv - d).rgb)) + abs(lum(src(uv + d * vec2(1, -1)).rgb) - lum(src(uv - d * vec2(1, -1)).rgb));
  return vec4(hsv(h) * (1.0 - smoothstep(0.12, 0.35, e * p1 * 0.5)), c.a);
}
