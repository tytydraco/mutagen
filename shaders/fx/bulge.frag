//@ Bulge and pinch | Distort
//@p Amount | -1 1 0.5 | number | -10 10
//@p Radius | 0.1 1.2 0.5 | number | 0.1 12
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 o = C(vec2(p2, p3)), p = C(uv) - o;
  float r = length(p) / p1;
  float k = r < 1.0 ? pow(max(r, 0.001), p0 > 0.0 ? p0 * 1.5 : p0 * 0.75) : 1.0;
  return src(U(p * k + o));
}
