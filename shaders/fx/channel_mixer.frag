//@ Channel mixer | Color
//@p Red from green | -1 1 0.4 | number | -4 10
//@p Red from blue | -1 1 0 | number | -4 10
//@p Green from red | -1 1 0 | number | -4 10
//@p Green from blue | -1 1 0.4 | number | -2 10
//@p Blue from red | -1 1 0.4 | number | -4 10
//@p Blue from green | -1 1 0 | number | -4 10
//@p Preserve brightness | 0 1 1
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = c.rgb;
  vec3 k = vec3(p0 + p1, p2 + p3, p4 + p5);
  vec3 o = vec3(v.r + p0 * v.g + p1 * v.b, v.g + p2 * v.r + p3 * v.b, v.b + p4 * v.r + p5 * v.g);
  return vec4(o / mix(vec3(1.0), max(1.0 + k, 0.35), p6), c.a);
}
