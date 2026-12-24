//@ Bloom | Blur and light
//@p Radius | 0.005 0.12 0.035 | number | 0.005 1.2
//@p Threshold | 0 0.9 0.45
//@p Strength | 0 3 1.1 | number | 0 30
//@p Tint | 0 1 0.08 | hue
//@p Tint amount | 0 1 0.2
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 b = max(blr(uv).rgb - p1 * 0.7, 0.0) / (1.0 - p1 * 0.7);
  b *= p2 * mix(vec3(1.0), hsv(vec3(p3, 0.8, 1.3)), p4);
  return vec4(1.0 - (1.0 - c.rgb) * (1.0 - sat3(b)), c.a);
}
