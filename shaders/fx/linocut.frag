//@ Linocut | Stylize
//@p Cut size | 0.006 0.05 0.016 | log | 0.0006 0.5
//@p Level | 0.1 0.9 0.5
//@p Follow shapes | 0 1 0.7 | number | 0 10
//@p Ink hue | 0 1 0 | hue
//@p Ink color | 0 1 0
//@p Smoothness | 0.002 0.03 0.008 | number | 0.002 0.3
//@blur 5 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float e = max(p5, 2.0 / R()), l = lum(blr(uv).rgb);
  vec2 g = vec2(lum(blr(uv + L(vec2(e, 0))).rgb) - lum(blr(uv - L(vec2(e, 0))).rgb), lum(blr(uv + L(vec2(0, e))).rgb) - lum(blr(uv - L(vec2(0, e))).rgb));
  vec2 p = C(uv); float a = mix(0.6, atan(g.y, g.x), p2 * smoothstep(0.01, 0.06, length(g))), n = noise(p * 18.0 + SEED);
  float s = abs(fract((l * 5.0 * p2 * 0.1 / p0 * 0.05 + (rot(-0.6) * p).y / p0) + n * 0.5) - 0.5) * 2.0, t = (l - p1) * 2.2 + 0.5;
  float k = smoothstep(-0.08, 0.08, t - s * 0.9 - 0.05); return vec4(mix(hsv(vec3(p3, p4, 0.08 + p4 * 0.45)), vec3(0.95, 0.93, 0.88), k), c.a);
}
