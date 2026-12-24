//@ Posterize | Color
//@p Levels | 2 12 5 | int | 2 120
//@p Softness | 0 1 0.1
//@p Gamma | 0.4 2.5 1 | number | 0.04 25
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = pow(c.rgb, vec3(p2)) * (p0 - 1.0);
  vec3 f = fract(v), w = vec3(0.5 * p1 + 0.01);
  v = (floor(v) + smoothstep(0.5 - w, 0.5 + w, f)) / (p0 - 1.0);
  return vec4(pow(v, vec3(1.0 / p2)), c.a);
}
