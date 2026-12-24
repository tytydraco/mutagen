//@ Signal tear | Glitch
//@p Strength | 0 0.6 0.15 | number | 0 6
//@p Position | 0 1 0.5
//@p Height | 0.02 1 0.25 | number | 0.005 10
//@p Jitter | 0 1 0.5 | number | 0 10
//@p Color split | 0 1 0.4 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float d = (uv.y - p1) / p2, k = exp(-d * d * 4.0), s = (sin(d * 7.0 + SEED) + (hash1(floor(uv.y * 260.0) + SEED) - 0.5) * p3 * 2.0) * k * p0;
  vec4 c = src(uv + vec2(s, 0)); return vec4(src(uv + vec2(s * (1.0 + p4), 0)).r, c.g, src(uv + vec2(s * (1.0 - p4), 0)).b, c.a);
}
