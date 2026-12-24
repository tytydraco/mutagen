//@ Hexagon grid | Generate
//@p Size | 0.02 0.4 0.1 | log | 0.002 1.6
//@p Palette | 0 9 1 | palette
//@p Style | 0 2 0 | choice: Random tiles, Rings, Outline
//@p Line width | 0 0.5 0.08
//@p Wave | 0 1 0.3 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) / p0, r = vec2(1.0, 1.7320508), h = r * 0.5, a = mod(p, r) - h, b = mod(p - h, r) - h, g = dot(a, a) < dot(b, b) ? a : b, i = p - g; vec2 q = abs(g); float d = max(dot(q, normalize(r)), q.x);
  float v = mix(hash(floor(i * 4.0 + 0.5) + SEED + 90.0), 0.5 + 0.5 * sin(length(i) * p0 * 14.0 + SEED), p4); if (p2 > 0.5 && p2 < 1.5) v = fract(v + d * 3.0); float k = smoothstep(0.5 - p3 * 0.5 - 0.01, 0.5 - p3 * 0.5 + 0.01, d);
  return vec4(p2 > 1.5 ? palette(p1, v) * k : palette(p1, v) * (1.0 - k), src(uv).a);
}
