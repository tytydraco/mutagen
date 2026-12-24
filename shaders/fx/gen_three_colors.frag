//@ Three-color gradient | Generate
//@p First | 0B486B | color
//@p Middle | F5D0A9 | color
//@p Last | F56217 | color
//@p Angle | 0 360 90 | deg
//@p Middle position | 0.05 0.95 0.5
//@p Hard edges | 0 1 0
//@p Wave | 0 0.3 0 | number | 0 3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p3) * C(uv); float t = sat1(p.x + 0.5 + p6 * sin(p.y * TAU * 1.5));
  float a = sat1(t / p4), b = sat1((t - p4) / (1.0 - p4)); a = mix(a, step(0.5, a), p5); b = mix(b, step(0.5, b), p5);
  return vec4(mix(mix(rgb(p0), rgb(p1), a), rgb(p2), b), src(uv).a);
}
