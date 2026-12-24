//@ Waves | Distort
//@p Horizontal amount | 0 0.2 0.04
//@p Horizontal wavelength | 0.02 1 0.25
//@p Vertical amount | 0 0.2 0.04 | number | 0 2
//@p Vertical wavelength | 0.02 1 0.25 | number | 0.002 10
//@p Phase | 0 360 0 | deg
//@p Shape | 0 2 0 | choice: Sine, Triangle, Square
#version 460 core
#include "lib.glsl"

float wv(float t) {
  float s = sin(t);
  return p5 < 0.5 ? s : p5 < 1.5 ? asin(s) / 1.5708 : sign(s);
}
vec4 fx(vec2 uv) {
  vec2 p = C(uv);
  p += vec2(wv(p.y / p1 * TAU + p4) * p0, wv(p.x / p3 * TAU + p4) * p2);
  return src(U(p));
}
