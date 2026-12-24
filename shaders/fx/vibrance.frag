//@ Vibrance | Color
//@p Vibrance | -1 3 1.2 | number | -10 30
//@p Protect vivid colors | 0 1 0.7
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float s = toHsv(c.rgb).y;
  return vec4(mix(vec3(lum(c.rgb)), c.rgb, 1.0 + p0 * (1.0 - s * p1)), c.a);
}
