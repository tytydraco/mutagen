//@ Polar coordinates | Distort
//@p Mode | 0 1 0 | choice: Wrap to circle, Unwrap
//@p Rotation | 0 360 0 | deg
//@p Zoom | 0.3 3 1 | number | 0.03 30
//@p Repeats | 1 6 2 | int | 1 60
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  if (p0 < 0.5) {
    vec2 p = C(uv) / p2;
    return src(vec2(fract(atan(p.x, p.y) / TAU + 0.5 + p1 / TAU) * p3, 1.0 - length(p) * 1.6));
  }
  float a = uv.x * TAU * p3 + p1, r = uv.y * 0.7 / p2;
  return src(U(vec2(sin(a), cos(a)) * r));
}
