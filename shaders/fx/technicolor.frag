//@ Two-strip film | Color
//@p Strength | 0 1 1 | number | 0 10
//@p Red strip | 0.5 2 1.1 | number | 0.05 20
//@p Teal strip | 0.5 2 1 | number | 0.05 20
//@p Contrast | 0.6 2 1.2 | number | 0.06 20
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float r = c.r * p1, g = (c.g * 0.6 + c.b * 0.4) * p2;
  vec3 v = 1.0 - (1.0 - vec3(r, r * 0.28, r * 0.18)) * (1.0 - vec3(g * 0.1, g * 0.78, g * 0.74));
  return vec4(mix(c.rgb, (v - 0.5) * p3 + 0.5, p0), c.a);
}
