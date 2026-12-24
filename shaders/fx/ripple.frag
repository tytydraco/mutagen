//@ Ripple | Distort
//@p Amount | 0 0.15 0.03 | number | 0 1.5
//@p Wavelength | 0.01 0.4 0.08 | number | 0.001 4
//@p Phase | 0 360 0 | deg
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Shine | 0 1 0.2 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 o = C(vec2(p3, p4)), p = C(uv) - o;
  float r = length(p), w = r / p1 * TAU + p2;
  vec4 c = src(U(p + p / max(r, 0.001) * sin(w) * p0 + o));
  return vec4(c.rgb * (1.0 + cos(w) * p5 * 0.6), c.a);
}
