//@ Ordered dither | Stylize
//@p Pixel size | 0.002 0.03 0.005 | log | 0.002 0.3
//@p Levels | 2 8 2 | int | 2 80
//@p Color | 0 2 1 | choice: Mono, RGB, Palette
//@p Palette | 0 9 0 | palette
//@p Strength | 0 1.5 1 | number | 0 15
#version 460 core
#include "lib.glsl"

float b2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float b8(vec2 a) { return (b2(a * 0.25) * 0.25 + b2(a * 0.5)) * 0.25 + b2(a); }
vec4 fx(vec2 uv) {
  float s = max(p0, 1.0 / R()); vec2 i = floor(uv * uRes.xy / R() / s);
  vec4 c = src((i + 0.5) * s * R() / uRes.xy); float b = (b8(i) - 0.5) * p4, n = p1 - 1.0;
  if (p2 > 0.5 && p2 < 1.5) return vec4(floor(c.rgb * n + b + 0.5) / n, c.a);
  float l = sat1(floor(lum(c.rgb) * n + b + 0.5) / n);
  return vec4(p2 < 0.5 ? vec3(l) : palette(p3, l), c.a);
}
