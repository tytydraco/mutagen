//@ Color blocks | Generate
//@p Palette | 0 9 23 | palette
//@p Columns | 1 16 5 | int | 1 160
//@p Rows | 1 16 6 | int | 1 160
//@p Shuffle | 0 1 1
//@p Merge | 0 1 0.3
//@p Gap | 0 0.4 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 n = vec2(p1, p2), i = floor(uv * n), f = fract(uv * n);
  // Some blocks reach over their neighbor to the right.
  float left = i.x > 0.5 ? step(hash(i - vec2(1, 0) + SEED), p4 * 0.6) : 0.0, right = i.x < n.x - 1.5 ? step(hash(i + SEED), p4 * 0.6) : 0.0;
  vec2 id = vec2(i.x - left, i.y); float t = mix((id.x + id.y * n.x) / max(n.x * n.y - 1.0, 1.0), hash(id + SEED + 5.0), p3);
  vec2 d = min(f, 1.0 - f) / n * uRes.xy / R(); if (left > 0.5 && f.x < 0.5) d.x = 1.0; if (right > 0.5 && f.x > 0.5) d.x = 1.0;
  float g = p5 * 0.1; float k = p5 > 0.0 ? smoothstep(g, g + 1.5 / R(), min(d.x, d.y)) : 1.0;
  return vec4(mix(palette(p0, 0.0) * 0.6, palette(p0, t), k), src(uv).a);
}
