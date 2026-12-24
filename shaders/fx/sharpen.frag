//@ Unsharp mask | Blur and light
//@p Radius | 0.001 0.08 0.006 | log | 0.001 0.8
//@p Amount | 0 6 1.5
//@p Threshold | 0 0.2 0
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 d = c.rgb - blr(uv).rgb;
  return vec4(c.rgb + d * p1 * smoothstep(p2 - 0.001, p2 + 0.02, abs(d)), c.a);
}
