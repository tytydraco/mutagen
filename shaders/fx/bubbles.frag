//@ Magnifier bubbles | Distort
//@p Bubble size | 0.05 0.6 0.2 | number | 0.005 1.2
//@p Magnify | 0.2 4 0.45 | log | 0.2 40
//@p Shine | 0 1 0.5 | number | 0 10
//@p Coverage | 0 1 0.7
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0 + 30.0, i = floor(q), h = hash2(i + SEED); float r = 0.2 + 0.25 * hash(i + SEED + 2.0);
  vec2 ct = i + r + h * (1.0 - 2.0 * r), d = (q - ct) / r; float l = length(d);
  if (l > 1.0 || hash(i + SEED + 6.0) > p3) return src(uv);
  vec4 c = src(U((ct + d * r * mix(p1, 1.0, pow(l, 4.0)) - 30.0) * p0));
  return vec4(c.rgb * (1.0 - p2 * 0.4 * pow(l, 6.0)) + p2 * smoothstep(0.3, 0.05, length(d + vec2(0.35, 0.4))), c.a);
}
