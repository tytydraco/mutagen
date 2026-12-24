//@ Fire | Generate
//@p Height | 0.2 1.5 0.8 | number | 0.1 15
//@p Scale | 1 10 3 | log | 0.1 100
//@p Turbulence | 0 1 0.5 | number | 0 10
//@p Palette | 0 9 0 | palette
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * vec2(p1, p1 * 0.5) + seed2(); float w = fbm(p + fbm(p * 2.0) * p2 * 2.0), n = fbm(vec2(p.x + (w - 0.5) * p2 * 2.0, p.y * 1.3 + w) * 1.8); float t = n * 1.5 - (1.0 - uv.y) / p0 + 0.35; return vec4(palette(p3, sat1(t)), src(uv).a);
}
