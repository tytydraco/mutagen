//@ Triangle kaleidoscope | Distort
//@p Tile | 0.1 1.2 0.4 | number | 0.01 2.4
//@p Rotation | 0 360 0 | deg
//@p Source rotation | 0 360 0 | deg
//@p Source X | 0 1 0.5
//@p Source Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(p1) * C(uv) / p0;
  for (int i = 0; i < 12; i++) {
    p.y = abs(p.y); vec2 n = vec2(0.8660254, 0.5); float d = dot(p, vec2(0.8660254, -0.5)); if (d < 0.0) p -= 2.0 * d * vec2(0.8660254, -0.5);
    d = dot(p - vec2(0.5, 0.0), n); if (d > 0.0) p -= 2.0 * d * n;
  }
  return src(vec2(p3, p4) + L(rot(p2) * p * p0));
}
