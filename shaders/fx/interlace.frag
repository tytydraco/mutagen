//@ Interlace | Glitch
//@p Line size | 0.003 0.08 0.01 | log | 0.0003 0.8
//@p Offset | 0 0.2 0.03 | number | 0 2
//@p Alternate hue | 0 1 0.2
//@p Alternate brightness | -1 1 0 | number | -1 10
//@p Angle | 0 180 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p4) * C(uv); float o = mod(floor(p.y / p0), 2.0); p.x += (o - 0.5) * p1;
  vec4 c = src(U(rot(p4) * p)); return vec4(hueRot(c.rgb, o * p2 * TAU) * (1.0 + o * p3), c.a);
}
