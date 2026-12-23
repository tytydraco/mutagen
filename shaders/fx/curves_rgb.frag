//@ Channel gamma | Color
//@p Red | 0.25 4 0.7
//@p Green | 0.25 4 1
//@p Blue | 0.25 4 1.5
//@p S-curve | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = pow(c.rgb, 1.0 / uA.xyz);
  return vec4(mix(v, v * v * (3.0 - 2.0 * v), p3), c.a);
}
