//@ Cubism | Stylize
//@p Tile size | 0.03 0.4 0.12 | number | 0.003 4
//@p Spin | 0 1 0.5 | number | 0 10
//@p Scatter | 0 1 0.5 | number | 0 10
//@p Layers | 1 6 4 | int
//@p Edge shading | 0 1 0.3 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); vec4 c = src(uv);
  for (int k = 0; k < 6; k++) {
    if (float(k) < p3) {
      float s = p0 * (1.4 - float(k) * 0.15); vec2 i = floor(p / s + float(k) * 0.37);
      vec2 h = hash2(i + SEED + float(k) * 13.0), o = (i + 0.5 - float(k) * 0.37) * s;
      vec2 q = rot((h.x - 0.5) * PI * p1) * (p - o - (h - 0.5) * s * 0.5) / s; float e = max(abs(q.x), abs(q.y));
      if (e < 0.42 && hash(i + float(k) * 7.0 + SEED) < 0.75) {
        c = src(U(p + (h.yx - 0.5) * p2 * s * 2.0)); c.rgb *= 1.0 - p4 * smoothstep(0.2, 0.42, e) * (q.x > 0.0 ? 1.0 : 0.3);
      }
    }
  }
  return c;
}
