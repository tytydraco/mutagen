//@ Gaussian blur | Blur and light
//@p Radius | 0.002 0.12 0.02 | log | 0.002 1
//@p Red | 0 1 1
//@p Green | 0 1 1
//@p Blue | 0 1 1
//@p Soften see-through edges | 0 1 1
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv), b = p0 > 0.0 ? blr(uv) : c;
  return vec4(mix(c.rgb, b.rgb, uA.yzw), mix(c.a, b.a, p4));
}
