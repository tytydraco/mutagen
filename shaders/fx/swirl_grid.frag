//@ Swirl tiles | Distort
//@p Cell size | 0.05 0.8 0.25 | number | 0.005 8
//@p Twist | -540 540 180 | deg | -5400 5400
//@p Alternate direction | 0 1 1 | choice: No, Yes
//@p Offset rows | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0; q.x += mod(floor(q.y), 2.0) * 0.5 * p3; vec2 i = floor(q), f = fract(q) - 0.5;
  float k = sat1(1.0 - length(f) * 2.0), s = p2 > 0.5 && mod(i.x + i.y, 2.0) > 0.5 ? -1.0 : 1.0;
  vec2 g = rot(p1 * k * k * s) * f + 0.5 + i; g.x -= mod(i.y, 2.0) * 0.5 * p3; return src(U(g * p0));
}
