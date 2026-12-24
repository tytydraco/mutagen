//@ Liquid marble | Distort
//@p Flow | 0 1.5 0.5 | number | 0 15
//@p Scale | 0.5 8 2 | log | 0.05 80
//@p Folds | 0 6 3 | number | 0 60
//@p Shading | 0 1 0.25 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), q = p * p1 + seed2();
  vec2 a = vec2(fbm(q), fbm(q + 5.2)) - 0.5;
  vec2 b = vec2(fbm(q + a * p2 + 1.7), fbm(q + a * p2 + 8.3)) - 0.5;
  vec4 c = src(U(p + b * p0));
  return vec4(c.rgb * (1.0 + (b.x + b.y) * p3 * 3.0), c.a);
}
