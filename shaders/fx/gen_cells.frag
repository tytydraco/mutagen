//@ Cells | Generate
//@p Scale | 2 40 8 | log | 0.2 400
//@p Style | 0 3 0 | choice: Bubbles, Cracks, Flat, Ridges
//@p Palette | 0 9 1 | palette
//@p Contrast | 0.5 3 1.2 | number | 0.25 30
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) * p0 + 100.0, id = vec2(0.0); float m = 9.0, n = 9.0;
  for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
    vec2 i = floor(q) + vec2(float(x), float(y)); float l = length(q - i - hash2(i + SEED));
    if (l < m) { n = m; m = l; id = i; } else if (l < n) n = l;
  }
  float t = p1 < 0.5 ? 1.0 - m : p1 < 1.5 ? smoothstep(0.0, 0.15, n - m) : p1 < 2.5 ? hash(id + SEED + 1.0) : n - m;
  return vec4(palette(p2, sat1((t - 0.5) * p3 + 0.5)), src(uv).a);
}
