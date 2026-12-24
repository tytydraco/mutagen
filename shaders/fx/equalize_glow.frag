//@ Prism curve | Color
//@p Spread | 0 1 0.4 | number | 0 4
//@p Steepness | 1 20 7 | number | 1 200
//@p Center | 0.1 0.9 0.5
//@p Keep color | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 m = mix(vec3(lum(c.rgb)), c.rgb, p3), t = p2 + vec3(-1.0, 0.0, 1.0) * p0 * 0.4;
  return vec4(1.0 / (1.0 + exp(-(m - t) * p1)), c.a);
}
