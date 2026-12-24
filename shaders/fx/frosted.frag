//@ Frosted glass | Distort
//@p Spread | 0 0.15 0.025 | number | 0 1.5
//@p Grain size | 0.001 0.03 0.002 | log | 0.0001 0.3
//@p Direction | 0 2 0 | choice: Both, Horizontal, Vertical
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 h = hash2(floor(C(uv) / p1 + 500.0) + SEED) - 0.5;
  if (p2 > 0.5) h *= p2 < 1.5 ? vec2(1.0, 0.0) : vec2(0.0, 1.0);
  return src(uv + L(h * p0 * 2.0));
}
