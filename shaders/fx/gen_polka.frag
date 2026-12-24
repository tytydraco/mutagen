//@ Polka dots | Generate
//@p Dots | FFFFFF | color
//@p Background | E76F8A | color
//@p Spacing | 0.02 0.5 0.11 | log | 0.005 2
//@p Dot size | 0.1 1 0.5
//@p Angle | 0 90 30 | deg
//@p Second color | FFD166 | color
//@p Second amount | 0 1 0
//@p Size variety | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = rot(-p4) * C(uv) / p2, i = floor(q); float e = 1.0 / (R() * p2), r = p3 * 0.5 * (1.0 - p7 * hash(i + SEED + 3.0));
  float k = smoothstep(r + e, r - e, length(q - i - 0.5));
  return vec4(mix(rgb(p1), hash(i + SEED) < p6 ? rgb(p5) : rgb(p0), k), src(uv).a);
}
