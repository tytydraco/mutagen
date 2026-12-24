//@ Displace by itself | Distort
//@p Amount | -0.5 0.5 0.12 | number | -5 5
//@p Angle | 0 360 45 | deg
//@p Smoothness | 0.001 0.06 0.012 | number | 0.001 0.6
//@p Direction by hue | 0 1 0 | number | 0 10
//@blur 2 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec3 b = blr(uv).rgb;
  float a = p1 + toHsv(b).x * TAU * p3;
  return src(uv + L(vec2(cos(a), sin(a)) * (lum(b) - 0.5) * 2.0 * p0));
}
