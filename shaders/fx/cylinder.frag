//@ Cylinder and bow | Distort
//@p Curve | -1 1 0.6 | number | -10 10
//@p Angle | 0 180 0 | deg
//@p Repeat | 1 6 1 | int | 1 60
//@p Shading | 0 1 0.5 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p1) * C(uv); float w = 1.42 / p2, i = floor(p.x / w + 0.5), x = (p.x - i * w) / w * 2.0, z = sqrt(max(1.0 - x * x, 0.0));
  p.x = i * w + mix(x, asin(clamp(x, -1.0, 1.0)) / 1.5708, abs(p0)) * w * 0.5; p.y *= 1.0 + p0 * (z - 0.5) * 0.7;
  vec4 c = src(U(rot(p1) * p)); return vec4(c.rgb * mix(1.0, 0.25 + z * 0.9, p3), c.a);
}
