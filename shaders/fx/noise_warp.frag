//@ Noise warp | Distort
//@p Amount | 0 0.6 0.15 | number | 0 6
//@p Scale | 0.5 14 3 | log | 0.05 140
//@p Detail | 0 1 0.4 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), q = p * p1 + seed2();
  vec2 a = vec2(noise(q), noise(q + 31.7)), b = vec2(fbm(q), fbm(q + 31.7));
  return src(U(p + (mix(a, b, p2) - 0.5) * p0 * 2.0));
}
