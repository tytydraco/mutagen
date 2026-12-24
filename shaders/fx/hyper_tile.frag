//@ Hexagon mirror tiles | Distort
//@p Size | 0.1 1.2 0.4 | number | 0.01 2.4
//@p Rotation | 0 360 0 | deg
//@p Source zoom | 0.3 3 1 | number | 0.03 12
//@p Source X | 0 1 0.5
//@p Source Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(p1) * C(uv) / p0, r = vec2(1.0, 1.7320508), h = r * 0.5;
  vec2 a = mod(p, r) - h, b = mod(p - h, r) - h;
  vec2 g = dot(a, a) < dot(b, b) ? a : b;
  float t = atan(g.y, g.x), n = PI / 3.0;
  t = abs(mod(t, n) - n * 0.5);
  return src(vec2(p3, p4) + L(vec2(cos(t), sin(t)) * length(g) * p0 / p2));
}
