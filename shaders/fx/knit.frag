//@ Knitted wool | Texture
//@p Stitch size | 0.01 0.1 0.028 | log | 0.001 1
//@p Relief | 0 1 0.7 | number | 0 10
//@p Fuzz | 0 1 0.4 | number | 0 10
//@p Color steps | 2 24 10 | int | 2 240
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0; float s = fract(q.x) - 0.5; q.y -= abs(s) * 1.3; vec2 i = floor(q), f = fract(q) - 0.5; vec4 c = src(U((i + vec2(0.5, 0.9)) * p0)); c.rgb = floor(c.rgb * p3 + 0.5) / p3;
  float d = length(vec2((abs(s) - 0.25) * 3.4, f.y * 1.7)), y = noise(vec2(C(uv).x + C(uv).y * sign(s), C(uv).y) * 380.0); return vec4(c.rgb * mix(1.0, 1.2 - 0.85 * d * d, p1) * (1.0 + (y - 0.5) * p2 * 0.7), c.a);
}
