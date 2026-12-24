//@ Kaleidoscope | Distort
//@p Segments | 2 24 6 | int | 2 240
//@p Rotation | 0 360 0 | deg
//@p Source rotation | 0 360 30 | deg
//@p Zoom | 0.3 3 1 | number | 0.03 12
//@p Source X | 0 1 0.5
//@p Source Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) / p3;
  float n = TAU / p0, a = atan(p.y, p.x) + p1;
  a = abs(mod(a, n) - n * 0.5) + p2;
  return src(vec2(p4, p5) + L(vec2(cos(a), sin(a)) * length(p)));
}
