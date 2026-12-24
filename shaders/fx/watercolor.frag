//@ Watercolor | Stylize
//@p Bleed | 0 0.06 0.015 | number | 0 0.6
//@p Pigment edges | 0 4 1.5 | number | 0 40
//@p Paper grain | 0 1 0.4 | number | 0 10
//@p Lightness | 0 0.6 0.2 | number | 0 2.4
//@p Steps | 3 12 6 | int | 3 120
//@blur 0 0.5
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), w = vec2(fbm(p * 9.0 + seed2()), fbm(p * 9.0 + 40.0 + seed2())) - 0.5;
  vec2 q = uv + L(w * p0 * 2.0); vec3 c = blr(q).rgb; float l = lum(c);
  float t = floor(l * p4 + 0.5) / p4;
  vec3 v = c * mix(1.0, t / max(l, 0.05), 0.6);
  float e = length(blr(q + L(vec2(0.004, 0))).rgb - blr(q - L(vec2(0.004, 0))).rgb) + length(blr(q + L(vec2(0, 0.004))).rgb - blr(q - L(vec2(0, 0.004))).rgb);
  v = mix(v, vec3(1.0), p3) * (1.0 - min(e * p1, 0.6));
  v *= 1.0 - p2 * 0.35 * fbm(p * 130.0) * (0.4 + fbm(p * 5.0 + 9.0));
  return vec4(v * 1.08, src(uv).a);
}
