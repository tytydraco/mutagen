//@ Shifted strips | Distort
//@p Strips | 2 80 14 | int | 2 800
//@p Shift | 0 0.8 0.15 | number | 0 8
//@p Angle | 0 180 90 | deg
//@p Pattern | 0 2 0 | choice: Random, Alternate, Sine
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p2) * C(uv);
  float i = floor((p.x + 1.0) * p0 * 0.5);
  float s = p3 < 0.5 ? hash1(i + SEED) * 2.0 - 1.0 : p3 < 1.5 ? mod(i, 2.0) * 2.0 - 1.0 : sin(i * 0.9);
  p.y += s * p1;
  return src(U(rot(p2) * p));
}
