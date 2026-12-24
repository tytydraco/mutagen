//@ Channel gamma | Color
//@p Red | 0.25 4 0.7 | number | 0.025 40
//@p Green | 0.25 4 1 | number | 0.0625 40
//@p Blue | 0.25 4 1.5 | number | 0.125 40
//@p S-curve | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = pow(c.rgb, 1.0 / uA.xyz);
  return vec4(mix(v, v * v * (3.0 - 2.0 * v), p3), c.a);
}
