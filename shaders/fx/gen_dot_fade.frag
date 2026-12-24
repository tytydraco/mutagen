//@ Dot fade | Generate
//@p Dots | 1D3557 | color
//@p Paper | F1FAEE | color
//@p Angle | 0 360 90 | deg
//@p Dot size | 0.01 0.15 0.035 | log | 0.0025 0.6
//@p Middle | -0.5 0.5 0
//@p Fade length | 0.1 2 1 | number | 0.025 20
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = rot(PI / 4.0) * C(uv) / p3, i = floor(q) + 0.5; vec2 c = rot(-PI / 4.0) * i * p3;
  float t = sat1(((rot(-p2) * c).x - p4) / p5 + 0.5), d = length(q - i), e = 1.0 / (R() * p3), r = t * 0.74;
  return vec4(mix(rgb(p1), rgb(p0), smoothstep(r + e, r - e, d) * step(0.001, t)), src(uv).a);
}
