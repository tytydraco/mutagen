//@ Curve bender | Color
//@p Waves | 0.5 6 1.5 | number | 0.05 60
//@p Bend | 0 1 0.6 | number | 0 10
//@p Phase | 0 360 0 | deg
//@p Channel spread | 0 1 0.15 | number | 0 2
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 ph = p2 + vec3(-1.0, 0.0, 1.0) * p3 * PI;
  vec3 w = 0.5 - 0.5 * cos(c.rgb * p0 * TAU + ph);
  return vec4(mix(c.rgb, w, p1), c.a);
}
