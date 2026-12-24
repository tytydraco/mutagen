//@ Transformed copy | Layer
//@p Move X | -1 1 0.08 | number | -10 10
//@p Move Y | -1 1 0 | number | -10 10
//@p Zoom | 0.3 3 1 | number | 0.03 12
//@p Rotation | 0 360 0 | deg
//@p Flip | 0 3 0 | choice: None, Horizontal, Vertical, Both
//@p Hue | 0 360 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p3) * (C(uv) - vec2(p0, p1)) / p2;
  if (p4 > 0.5 && (p4 < 1.5 || p4 > 2.5)) p.x = -p.x;
  if (p4 > 1.5) p.y = -p.y;
  vec4 c = src(U(p));
  return vec4(hueRot(c.rgb, p5), c.a);
}
