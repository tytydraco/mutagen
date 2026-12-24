//@ Shatter | Distort
//@p Pieces | 2 30 8 | log | 0.2 300
//@p Explode | 0 1 0.35 | number | 0 2
//@p Spin | 0 1 0.3 | number | 0 10
//@p Gap brightness | 0 1 0
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 o = C(vec2(p4, p5)), p = C(uv); vec4 r = vec4(vec3(p3), src(uv).a); float e = 1.0 + p1 * 1.1;
  vec2 w = (p - o) / e + o;
  vec2 b = floor(w * p0 + 80.0), id = vec2(0.0); float m = 9.0, n = 9.0; vec2 q = w * p0 + 80.0;
  for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) {
    vec2 i = b + vec2(float(x), float(y)), s = i + hash2(i + SEED); float l = length(q - s); if (l < m) { n = m; m = l; id = s; } else if (l < n) n = l;
  }
  if (n - m < p1 * 0.35) return r;
  vec2 ct = (id - 80.0) / p0; vec4 c = src(U(ct + rot((hash(floor(id * 9.0) + SEED) - 0.5) * p2 * 3.0) * (w - ct) * e)); return vec4(c.rgb * (0.85 + 0.3 * hash(floor(id * 7.0))), c.a);
}
