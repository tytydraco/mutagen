//@ Datamosh | Glitch
//@p Block size | 0.01 0.12 0.04 | log | 0.001 1.2
//@p Drag | 0 0.1 0.03 | number | 0 1
//@p Spread | 0 1 0.6
//@p Direction | 0 360 200 | deg
//@passes 8
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 i = floor(C(uv) / p0); vec3 m = src(U((i + 0.5) * p0)).rgb; float a = p3 + (toHsv(m).x - 0.5) * TAU * 0.5 + (hash(i + SEED + 90.0) - 0.5) * 2.0;
  float on = step(1.0 - p2, noise(i * 0.35 + SEED)); return src(uv - L(vec2(cos(a), sin(a)) * p1 * on * (0.3 + lum(m))));
}
