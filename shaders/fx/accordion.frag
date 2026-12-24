//@ Accordion folds | Distort
//@p Folds | 2 40 9 | int | 2 400
//@p Depth | 0 1 0.5 | number | 0 10
//@p Angle | 0 180 0 | deg
//@p Light | 0 1 0.5 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p2) * C(uv); float t = p.x * p0, i = floor(t), f = fract(t), s = mod(i, 2.0) * 2.0 - 1.0;
  p.y *= 1.0 + p1 * 0.4 * (s > 0.0 ? f : 1.0 - f); p.x = (i + 0.5 + (f - 0.5) * (1.0 + p1 * 0.6)) / p0;
  vec4 c = src(U(rot(p2) * p)); return vec4(c.rgb * (1.0 + s * p3 * 0.35 - p3 * 0.1), c.a);
}
