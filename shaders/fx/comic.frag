//@ Comic book | Stylize
//@p Dot size | 0.006 0.05 0.014 | log | 0.0006 0.5
//@p Outline | 0 8 4 | number | 0 80
//@p Color steps | 2 6 3 | int | 2 60
//@p Saturation | 0.5 2.5 1.6 | number | 0.05 5
//@p Yellowed paper | 0 1 0.4
//@blur 0 0.4
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 b = blr(uv).rgb, h = toHsv(b); float l = lum(b); vec2 q = rot(0.4) * C(uv) / p0; float d = length(fract(q) - 0.5);
  h.y = sat1(h.y * p3); float z = h.z * p2, k = step(d, 0.68 * sqrt(1.0 - fract(z))); h.z = min((floor(z) + 1.0 - k * 0.8) / p2, 1.0); vec2 e = L(vec2(p0 * 0.25 + 1.0 / R()));
  float g = abs(lum(blr(uv + e).rgb) - lum(blr(uv - e).rgb)) + abs(lum(blr(uv + e * vec2(1, -1)).rgb) - lum(blr(uv - e * vec2(1, -1)).rgb));
  return vec4(hsv(h) * mix(vec3(1.0), vec3(1.0, 0.95, 0.8), p4) * (1.0 - smoothstep(0.2, 0.45, g * p1 * 0.7)), c.a);
}
