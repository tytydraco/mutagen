//@ Text symbols | Stylize
//@p Size | 0.01 0.08 0.022 | log | 0.001 0.8
//@p Style | 0 2 0 | choice: Colored on black, Green screen, Ink on paper
//@p Contrast | 0.5 3 1.3 | number | 0.05 30
//@p Shuffle | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 s = vec2(0.6, 1.0) * p0, q = C(uv) / s, i = floor(q), f = fract(q) - 0.5; vec4 c = src(U((i + 0.5) * s)); f.x *= 0.7;
  float l = sat1((lum(c.rgb) - 0.5) * p2 + 0.5); if (p1 > 1.5) l = 1.0 - l; l = mix(l, hash(i + SEED + 60.0), p3 * 0.4); float w = 0.055, d = 9.0; vec2 a = abs(f);
  if (l > 0.12) d = length(f - vec2(0.0, 0.28)) - 0.03;
  if (l > 0.25) d = max(a.y - w * 0.6, a.x - 0.2);
  if (l > 0.38) d = min(max(a.x - w * 0.6, a.y - 0.2), max(a.y - w * 0.6, a.x - 0.2));
  if (l > 0.5) d = max(min(abs(f.x - f.y * 0.8), abs(f.x + f.y * 0.8)) - w * 0.7, a.y - 0.26);
  if (l > 0.62) d = abs(length(f * vec2(1.0, 0.75)) - 0.2) - w * 0.7;
  if (l > 0.74) d = max(min(min(abs(a.x - 0.1), abs(a.y - 0.12)) - w * 0.6, 9.0), max(a.x - 0.24, a.y - 0.34));
  if (l > 0.87) d = max(a.x - 0.25, a.y - 0.38);
  float k = smoothstep(0.03, -0.01, d); return vec4(p1 < 0.5 ? c.rgb * 1.3 * k : p1 < 1.5 ? vec3(0.15, 1.0, 0.35) * k * (0.35 + l) : mix(vec3(0.96, 0.94, 0.89), vec3(0.08), k), c.a);
}
