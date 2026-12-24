//@ Ink wash | Stylize
//@p Flow | 0 0.08 0.02 | number | 0 0.8
//@p Washes | 2 8 4 | int | 2 80
//@p Dry edge | 0 1 0.5
//@p Ink hue | 0 1 0.6 | hue
//@p Ink color | 0 1 0.15
//@p Color showing | 0 1 0
//@blur 0 0.7
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); vec2 w = vec2(fbm(p * 7.0 + seed2()), fbm(p * 7.0 + 30.0 + seed2())) - 0.5; vec4 b = blr(uv + L(w * p0 * 3.0));
  float t = lum(b.rgb) * p1, f = fract(t), l = (floor(t) + 0.4) / p1; l -= p2 * 0.18 * smoothstep(0.25, 0.0, f) * (0.5 + noise(p * 60.0));
  l = sat1(l * 1.15 + 0.05 - (1.0 - l) * (fbm(p * 90.0) - 0.5) * 0.2); vec3 k = mix(hsv(vec3(p3, p4, 0.1)), vec3(0.96, 0.95, 0.91), l);
  return vec4(mix(k, k * 0.4 + b.rgb * 0.75, p5), src(uv).a);
}
