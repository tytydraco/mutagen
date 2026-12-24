//@ Halation | Blur and light
//@p Radius | 0.003 0.06 0.015 | number | 0.003 0.6
//@p Strength | 0 3 1.4 | number | 0 30
//@p Hue | 0 1 0.02 | hue
//@p Threshold | 0 0.9 0.4
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float h = max(lum(blr(uv).rgb) - lum(c.rgb) * 0.6 - p3 * 0.4, 0.0);
  return vec4(c.rgb + hsv(vec3(p2, 0.85, 1.0)) * h * p1 * 1.6, c.a);
}
