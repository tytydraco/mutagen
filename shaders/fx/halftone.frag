//@ Halftone | Stylize
//@p Dot size | 0.005 0.08 0.016 | log | 0.0005 0.8
//@p Angle | 0 90 30 | deg
//@p Contrast | 0.5 3 1.3 | number | 0.05 30
//@p Ink | 0 2 0 | choice: Image colors, Black on white, Color on black
//@p Shape | 0 2 0 | choice: Dots, Lines, Squares
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(p1) * C(uv) / p0, i = floor(p) + 0.5, f = p - i;
  vec4 c = src(U(rot(-p1) * i * p0));
  float l = sat1((lum(c.rgb) - 0.5) * p2 + 0.5), dk = p3 > 1.5 ? l : 1.0 - l;
  float d = p4 < 0.5 ? length(f) : p4 < 1.5 ? abs(f.y) : max(abs(f.x), abs(f.y));
  float r = (p4 < 0.5 ? 0.72 : 0.5) * sqrt(dk);
  float aa = 1.0 / (p0 * R()), k = 1.0 - smoothstep(r - aa, r + aa, d);
  if (p3 < 0.5) return vec4(mix(vec3(0.97), c.rgb * 0.85, k), c.a);
  if (p3 < 1.5) return vec4(vec3(1.0 - k) * 0.97 + 0.02, c.a);
  return vec4(c.rgb * 1.2 * k, c.a);
}
