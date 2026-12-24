//@ Curl flow | Distort
//@p Strength | 0 0.1 0.03 | number | 0 0.4
//@p Scale | 0.5 14 3 | log | 0.05 140
//@p Smear | 0 1 0.6 | number | 0 10
//@passes 6
#version 460 core
#include "lib.glsl"

float pot(vec2 p) { return fbm(p * p1 + seed2()); }
vec4 fx(vec2 uv) {
  vec2 p = C(uv); float e = 0.01;
  vec2 g = vec2(pot(p + vec2(0, e)) - pot(p - vec2(0, e)), pot(p - vec2(e, 0)) - pot(p + vec2(e, 0))) / (2.0 * e);
  vec2 d = g / p1 * p0;
  vec4 a = src(U(p - d));
  return mix(a, (a + src(U(p - d * 0.5)) + src(U(p - d * 1.5))) / 3.0, p2);
}
