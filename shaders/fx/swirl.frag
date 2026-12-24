//@ Swirl | Distort
//@p Angle | -720 720 160 | deg | -7200 7200
//@p Radius | 0.1 1.2 0.6 | number | 0.1 12
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 o = C(vec2(p2, p3)), p = C(uv) - o;
  float k = sat1(1.0 - length(p) / p1);
  return src(U(rot(p0 * k * k) * p + o));
}
