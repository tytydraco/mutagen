//@ Crosshatch | Stylize
//@p Spacing | 0.005 0.05 0.013 | log | 0.0005 0.5
//@p Thickness | 0.05 0.6 0.22
//@p Color | 0 1 0
//@p Roughness | 0 1 0.4 | number | 0 10
//@p Darkness | 0.5 2 1 | number | 0.125 8
#version 460 core
#include "lib.glsl"

float ht(vec2 p, float a) {
  p = rot(a) * p; p.y += (noise(p * 8.0 + SEED) - 0.5) * p3 * 0.03;
  float aa = 1.5 / (p0 * R()), d = abs(fract(p.y / p0) - 0.5);
  return 1.0 - smoothstep(p1 * 0.5 - aa * 0.5, p1 * 0.5 + aa * 0.5, d);
}
vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = C(uv); float l = lum(c.rgb) / p4, k = 0.0;
  k = max(k, ht(p, 0.785) * smoothstep(0.82, 0.74, l) * 0.6);
  k = max(k, ht(p, -0.785) * smoothstep(0.62, 0.54, l) * 0.75);
  k = max(k, ht(p, 0.1) * smoothstep(0.42, 0.34, l) * 0.9);
  k = max(k, ht(p, 1.6) * smoothstep(0.24, 0.16, l));
  return vec4(mix(vec3(0.97, 0.96, 0.93), c.rgb * p2 * 0.7, k), c.a);
}
