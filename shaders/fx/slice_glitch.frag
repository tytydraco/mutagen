//@ Slice glitch | Glitch
//@p Slices | 3 80 20 | log | 0.3 800
//@p Shift | 0 0.6 0.12 | number | 0 6
//@p Frequency | 0 1 0.4
//@p Color split | 0 1 0.4 | number | 0 10
//@p Block width | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float y = floor(uv.y * p0 + noise(vec2(uv.y * p0 * 0.4, SEED)) * 3.0), on = step(1.0 - p2, hash(vec2(y, SEED)));
  float b = floor(uv.x * (2.0 + hash(vec2(y, SEED + 3.0)) * 8.0)); on *= step(p4 * 0.7, hash(vec2(b, y + SEED * 2.0)));
  float s = (hash(vec2(y, SEED + 9.0)) - 0.5) * 2.0 * p1 * on, e = p3 * 0.04 * on;
  vec4 c = src(uv + vec2(s, 0)); return vec4(src(uv + vec2(s + e, 0)).r, c.g, src(uv + vec2(s - e, 0)).b, c.a);
}
