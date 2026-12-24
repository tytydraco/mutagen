//@ Bubble fractal | Generate
//@p Scale | 0.8 1.6 1.15 | number | 0.08 1.6
//@p Zoom | 0.3 4 1 | log | 0.03 40
//@p Offset X | -1 1 0 | number | -2 2
//@p Offset Y | -1 1 0 | number | -2 2
//@p Palette | 0 9 8 | palette
//@p Color cycles | 0.5 6 2 | number | 0.05 60
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * 2.5 / p1 + vec2(p2, p3); float s = 1.0, t = 1e9;
  for (int i = 0; i < 8; i++) { p = -1.0 + 2.0 * fract(0.5 * p + 0.5); float r = dot(p, p), k = p0 / r; t = min(t, r); p *= k; s *= k; }
  float d = 0.25 * abs(p.y) / s; return vec4(palette(p4, 1.0 - abs(mod(sqrt(t) * p5, 2.0) - 1.0)) * smoothstep(0.0, 0.004, d + 0.0005), src(uv).a);
}
