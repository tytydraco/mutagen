//@ Mirror | Distort
//@p Angle | 0 360 0 | deg
//@p Position | -0.5 0.5 0 | number | -1 5
//@p Both ways | 0 1 0 | choice: No, Yes
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p0) * C(uv);
  p.x = p1 + abs(p.x - p1);
  if (p2 > 0.5) p.y = abs(p.y);
  return src(U(rot(p0) * p));
}
