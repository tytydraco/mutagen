//@ Folded space | Distort
//@p Folds | 1 9 4 | int
//@p Angle | 0 180 35 | deg
//@p Offset | 0 0.6 0.2 | number | 0 6
//@p Scale | 1 1.8 1.15 | number | 0.1 18
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv);
  for (int i = 0; i < 9; i++) {
    if (float(i) < p0) { p = abs(p) - p2; p = rot(p1) * p * p3; }
  }
  return src(U(p));
}
