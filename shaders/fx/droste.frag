//@ Droste spiral | Distort
//@p Zoom step | 1.5 12 4 | number | 0.15 120
//@p Spiral arms | -4 4 1 | int | -40 40
//@p Rotation | 0 360 0 | deg
//@p Inner zoom | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * 1.5;
  float s = log(p0), r = log(max(length(p), 1e-4)), a = atan(p.y, p.x);
  float t = r + a / TAU * p1 * s + p3 * s;
  a += p2 - r * p1 * 0.35;
  float k = exp(mod(t, s) - s) * 1.0;
  return src(U(vec2(cos(a), sin(a)) * k * 0.7));
}
