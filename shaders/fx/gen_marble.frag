//@ Marble | Generate
//@p Palette | 0 9 5 | palette
//@p Veins | 1 20 5 | number | 0.1 200
//@p Swirl | 0 8 3 | number | 0 80
//@p Scale | 0.5 8 2 | log | 0.05 80
//@p Angle | 0 180 30 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(p4) * C(uv); float n = fbm(p * p3 + seed2()), m = fbm(p * p3 + n * p2 + 4.0);
  return vec4(palette(p0, pow(0.5 + 0.5 * sin((p.x * 2.0 + m * p2) * p1), 1.5)), src(uv).a);
}
