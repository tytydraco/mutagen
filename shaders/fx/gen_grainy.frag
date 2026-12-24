//@ Grainy gradient | Generate
//@p Palette | 0 9 8 | palette
//@p Angle | 0 360 60 | deg
//@p Grain | 0 1 0.45 | number | 0 4
//@p Grain size | 0.001 0.02 0.003 | log | 0.001 0.2
//@p Warp | 0 1 0.6 | number | 0 10
//@p Spread | 0.3 3 1.1 | number | 0.075 12
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), q = p * 1.3 + seed2(); p += (vec2(fbm(q), fbm(q + 7.0)) - 0.5) * p4 * 1.4;
  float t = (rot(-p1) * p).x / p5 + 0.5, g = hash(floor(C(uv) / p3) + SEED) - 0.5;
  return vec4(palette(p0, sat1(t + g * p2 * 0.6)), src(uv).a);
}
