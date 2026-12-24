//@ Two-color gradient | Generate
//@p From | FF5F6D | color
//@p To | 3A1C71 | color
//@p Shape | 0 4 0 | choice: Straight, Round, Diamond, Mirrored, Around
//@p Angle | 0 360 90 | deg
//@p Middle | 0.05 0.95 0.5
//@p Length | 0.05 3 1 | log | 0.005 12
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p3) * (C(uv) - C(vec2(p6, p7))), a = abs(p); float t;
  if (p2 < 0.5) t = p.x / p5 + 0.5; else if (p2 < 1.5) t = length(p) * 1.6 / p5; else if (p2 < 2.5) t = (a.x + a.y) * 1.4 / p5;
  else if (p2 < 3.5) t = a.x * 2.0 / p5; else t = 1.0 - abs(fract(atan(p.y, p.x) / TAU + 1.0) * 2.0 - 1.0);
  t = sat1(t); t = pow(t, log(0.5) / log(p4));
  return vec4(mix(rgb(p0), rgb(p1), t), src(uv).a);
}
