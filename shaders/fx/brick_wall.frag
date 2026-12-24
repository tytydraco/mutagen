//@ Brick wall | Texture
//@p Brick size | 0.03 0.4 0.12 | log | 0.003 4
//@p Mortar | 0.01 0.2 0.06 | number | 0.01 0.8
//@p Relief | 0 1 0.6 | number | 0 10
//@p Wear | 0 1 0.4
//@p Mortar brightness | 0 1 0.6
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 q = C(uv) / p0 * vec2(1.0, 2.4); q.x += mod(floor(q.y), 2.0) * 0.5; vec2 i = floor(q), f = fract(q), e = min(f, 1.0 - f) * vec2(1.0, 0.42); float n = noise(C(uv) * 60.0 + seed2());
  float d = min(e.x, e.y) + (n - 0.5) * p3 * 0.06, k = smoothstep(p1 * 0.4, p1 * 0.4 + 0.03, d); float s = 0.8 + 0.4 * hash(i + SEED + 50.0); s *= 1.0 + (f.y < 0.2 ? 0.25 : f.y > 0.85 ? -0.3 : 0.0) * p2; s *= 1.0 - p3 * 0.5 * smoothstep(0.55, 0.9, n);
  return vec4(mix(vec3(p4) * (0.8 + 0.3 * n) * (0.6 + 0.4 * c.rgb), c.rgb * mix(1.0, s, 0.4 + p2 * 0.6), k), c.a);
}
