//@ Dream glow | Blur and light
//@p Radius | 0.005 0.08 0.025 | number | 0.005 0.8
//@p Glow | 0 1 0.7 | number | 0 10
//@p Exposure | 0.5 2 1 | number | 0.125 20
//@p Saturation | 0 2.5 1.3 | number | 0 25
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 b = blr(uv).rgb;
  vec3 v = mix(c.rgb, (1.0 - (1.0 - c.rgb) * (1.0 - b)) * b * 1.5, p1) * p2;
  return vec4(mix(vec3(lum(v)), v, p3), c.a);
}
