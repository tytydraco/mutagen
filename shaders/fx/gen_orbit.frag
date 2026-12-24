//@ Orbit web | Generate
//@p Petals | 2 12 5 | int | 2 120
//@p Folds | 1 7 4 | int
//@p Scale | 1.1 2 1.5 | number | 0.11 20
//@p Glow | 0.002 0.04 0.01 | number | 0.0005 0.16
//@p Palette | 0 9 9 | palette
//@p Phase | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * 2.0, o = p; vec3 v = vec3(0.0);
  for (int i = 0; i < 7; i++) if (float(i) < p1) {
    float n = TAU / p0, a = atan(p.y, p.x), r = length(p); a = abs(mod(a, n) - n * 0.5); p = vec2(cos(a), sin(a)) * r;
    p = p * p2 - vec2(0.7, 0.25); float d = abs(sin(length(p) * 8.0 + p5 * TAU)) / 8.0;
    v += palette(p4, 1.0 - abs(mod(length(o) + float(i) * 0.23 + p5, 2.0) - 1.0)) * pow(p3 / max(d, 0.0015), 1.2);
  }
  return vec4(v / (1.0 + v * 0.6), src(uv).a);
}
