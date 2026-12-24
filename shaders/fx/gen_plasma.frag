//@ Plasma | Generate
//@p Palette | 0 9 9 | palette
//@p Scale | 1 20 5 | log | 0.1 200
//@p Turbulence | 0 4 1 | number | 0 40
//@p Color cycles | 0.5 5 1.2 | number | 0.05 50
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * p1 + seed2();
  for (int i = 1; i < 5; i++) { float f = float(i); p += p2 * 0.6 * vec2(sin(p.y * f * 0.8 + SEED), cos(p.x * f * 0.9)) / f; }
  float t = sin(p.x) + sin(p.y * 1.1) + sin((p.x + p.y) * 0.7) + sin(length(p - seed2()) * 1.3);
  return vec4(palette(p0, 0.5 + 0.5 * sin(t * p3)), src(uv).a);
}
