//@ Elastic bands | Distort
//@p Amount | 0 1 0.6
//@p Bands | 0.5 12 3
//@p Angle | 0 180 0 | deg
//@p Phase | 0 360 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) { vec2 p = rot(-p2) * C(uv); p.x += sin(p.x * p1 * TAU + p3) * p0 / (p1 * TAU) * 1.6; return src(U(rot(p2) * p)); }
