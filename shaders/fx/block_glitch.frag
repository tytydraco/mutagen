//@ Block glitch | Glitch
//@p Block size | 0.02 0.4 0.1 | log | 0.002 4
//@p Shift | 0 0.8 0.2 | number | 0 8
//@p Frequency | 0 1 0.3
//@p Recolor | 0 1 0.4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 g = C(uv) / p0 / vec2(1.8, 1.0), i = floor(g); i = floor(g * (1.0 + floor(hash(i + SEED) * 3.0)));
  vec2 h = hash2(i + SEED), k = hash2(i + SEED + 5.0); if (h.x > p2) return src(uv);
  vec4 c = src(uv + (k - 0.5) * p1);
  vec3 v = h.y < 0.33 ? c.gbr : h.y < 0.66 ? 1.0 - c.rgb : floor(c.rgb * 3.0 + 0.5) / 3.0;
  return vec4(mix(c.rgb, v, step(h.y + 0.001, 1.0) * p3), c.a);
}
