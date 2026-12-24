//@ Levels | Color
//@p Black | 0 0.6 0.05
//@p White | 0.4 1 0.95
//@p Gamma | 0.3 3 1.2 | number | 0.03 30
//@p Output black | 0 0.5 0
//@p Output white | 0.5 1 1
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = pow(sat3((c.rgb - p0) / max(p1 - p0, 0.02)), vec3(1.0 / p2));
  return vec4(mix(vec3(p3), vec3(p4), v), c.a);
}
