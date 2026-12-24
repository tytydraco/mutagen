//@ Square kaleidoscope | Distort
//@p Tile | 0.1 1.2 0.45 | number | 0.025 12
//@p Rotation | 0 360 20 | deg
//@p Source rotation | 0 360 0 | deg
//@p Source X | 0 1 0.5
//@p Source Y | 0 1 0.5
//@p Diagonal fold | 0 1 1 | choice: No, Yes
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(p1) * C(uv) / p0; p = abs(mod(p, 2.0) - 1.0); if (p5 > 0.5 && p.y > p.x) p = p.yx;
  return src(vec2(p3, p4) + L(rot(p2) * p * p0));
}
