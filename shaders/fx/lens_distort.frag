//@ Lens distortion | Distort
//@p Barrel | -1 1.5 0.5 | number | -10 15
//@p Edge | -1 1 0
//@p Zoom | 0.4 2 1 | number | 0.04 20
//@p Color fringe | 0 1 0.15 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) / p2;
  float r = dot(p, p);
  float k = 1.0 + p0 * r + p1 * r * r;
  vec4 c = src(U(p * k));
  float f = p3 * r * 0.15;
  return vec4(src(U(p * k * (1.0 + f))).r, c.g, src(U(p * k * (1.0 - f))).b, c.a);
}
