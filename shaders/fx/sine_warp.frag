//@ Sine space | Distort
//@p Frequency | 0.5 8 2 | number | 0.05 80
//@p Amount | 0 1 0.7 | number | 0 10
//@p Rotation | 0 360 0 | deg
//@p Phase | 0 360 0 | deg
#version 460 core
#include "lib.glsl"

float ch1(float x) { return 0.5 * (exp(x) + exp(-x)); }
float sh1(float x) { return 0.5 * (exp(x) - exp(-x)); }
vec4 fx(vec2 uv) {
  vec2 p = rot(p2) * C(uv), z = p * p0; z.x += p3;
  vec2 s = vec2(sin(z.x) * ch1(z.y), cos(z.x) * sh1(z.y)) * 0.4; return src(U(mix(p, s, p1)));
}
