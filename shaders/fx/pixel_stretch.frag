//@ Pixel sort | Glitch
//@p Threshold | 0.05 0.95 0.45
//@p Length | 0.03 1 0.35 | number | 0.03 10
//@p Angle | 0 360 90 | deg
//@p Stretch | 0 1 0 | choice: Bright areas, Dark areas
//@p Blend tail | 0 1 0.4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 d = -L(vec2(cos(p2), sin(p2)) * p1) / 64.0; vec4 c = src(uv), a = c, m = c; float n = 0.0;
  float s = p3 < 0.5 ? 1.0 : -1.0, live = 1.0, j = hash1(floor(dot(C(uv), vec2(-sin(p2), cos(p2))) * 500.0) + SEED + 700.0) * 0.12;
  for (int i = 0; i < 64; i++) {
    vec4 q = src(uv + d * float(i)); float l = lum(q.rgb);
    live *= step(0.0, s * (l - p0 - j)); if (live > 0.5) { a = q; n += 1.0; if (s * l > s * lum(m.rgb)) m = q; }
  }
  return n < 1.0 ? c : mix(m, mix(a, c, n / 64.0), p4);
}
