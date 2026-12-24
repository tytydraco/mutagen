//@ Power warp | Distort
//@p Power | -4 5 2 | number | -40 50
//@p Rotation | 0 360 0 | deg
//@p Zoom | 0.3 4 1 | number | 0.03 16
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = (C(uv) - C(vec2(p3, p4))) * 2.2 / p2; float n = floor(p0 + 0.5), r = pow(max(length(p), 0.02), n), a = atan(p.y, p.x) * n + p1;
  return src(U(vec2(cos(a), sin(a)) * r * 0.45));
}
