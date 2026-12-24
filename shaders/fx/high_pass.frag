//@ High pass | Blur and light
//@p Radius | 0.003 0.12 0.02 | number | 0.003 1.2
//@p Contrast | 0.5 5 1.8 | number | 0.05 50
//@p Color | 0 1 0.3
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 d = (c.rgb - blr(uv).rgb) * p1;
  return vec4(0.5 + mix(vec3(lum(d)), d, p2), c.a);
}
