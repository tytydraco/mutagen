//@ Clouds | Generate
//@p Scale | 0.5 16 3 | log | 0.125 160
//@p Contrast | 0.5 5 1.8 | number | 0.5 50
//@p Stretch | 0.1 5 1 | log | 0.01 50
//@p Palette | 0 9 1 | palette
//@p Colored | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float n = sat1((fbm(C(uv) * p0 * vec2(1.0, p2) + seed2()) - 0.5) * p1 + 0.5);
  return vec4(mix(vec3(n), palette(p3, n), p4), src(uv).a);
}
