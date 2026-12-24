//@ Altered vision | Color
//@p Kind | 0 3 0 | choice: No red cone, No green cone, No blue cone, Insect
//@p Strength | 0 1 1 | number | 0 10
//@p Boost | 0.5 2 1.1 | number | 0.25 8
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 v = c.rgb, o;
  if (p0 < 0.5) o = vec3(0.15 * v.r + 0.85 * v.g, 0.12 * v.r + 0.88 * v.g, v.b);
  else if (p0 < 1.5) o = vec3(0.37 * v.r + 0.63 * v.g, 0.3 * v.r + 0.7 * v.g, v.b * 0.97);
  else if (p0 < 2.5) o = vec3(v.r, 0.13 * v.b + 0.87 * v.g, 0.87 * v.g + 0.13 * v.b);
  else o = vec3(v.g, v.b, sat1(v.b * 1.6 - v.g * 0.7 + 0.1));
  return vec4(mix(v, o, p1) * p2, c.a);
}
