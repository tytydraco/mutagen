//@ Channel slip | Glitch
//@p Red move | 0 0.5 0.06 | number | 0 5
//@p Green move | 0 0.5 0 | number | 0 5
//@p Blue move | 0 0.5 0.06 | number | 0 5
//@p Red zoom | 0.7 1.5 1 | number | 0.07 15
//@p Blue zoom | 0.7 1.5 1.06 | number | 0.07 15
//@p Spin apart | -45 45 0 | deg | -450 450
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), h = vec2(cos(SEED), sin(SEED)), k = vec2(cos(SEED * 2.3), sin(SEED * 2.3)), j = vec2(cos(SEED * 3.7), sin(SEED * 3.7)); vec4 g = src(U(p + k * p1));
  return vec4(src(U(rot(p5) * p / p3 + h * p0)).r, g.g, src(U(rot(-p5) * p / p4 + j * p2)).b, g.a);
}
