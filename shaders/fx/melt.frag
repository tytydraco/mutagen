//@ Melt | Distort
//@p Drip | 0 0.8 0.25 | number | 0 8
//@p Drip width | 1 40 10 | log | 0.1 400
//@p Bright melts more | -1 1 0.5 | number | -10 10
//@p Direction | 0 360 90 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p3) * C(uv);
  float n = pow(fbm(vec2(p.y * p1, 3.0) + seed2()), 2.0) * 1.6;
  float l = lum(src(uv - L(vec2(cos(p3), sin(p3)) * n * p0 * 0.5)).rgb);
  p.x -= n * p0 * (1.0 + (l - 0.5) * 2.0 * p2);
  return src(U(rot(p3) * p));
}
