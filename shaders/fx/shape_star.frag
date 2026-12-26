//@ Star | Generate
//@layer
//@p Color | FFD166 | color
//@p Size | 0.02 2 0.8 | log | 0.01 6
//@p Stretch | 0.3 3 1 | log | 0.1 10
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Points | 3 24 5 | int
//@p Depth | 0 0.95 0.55
#version 460 core
#include "shape.glsl"

float sh(vec2 q) {
  vec2 f = fold(vec2(q.x / p2, q.y), p8), tip = vec2(p1 * 0.5, 0.0);
  vec2 dip = (1.0 - p9) * p1 * 0.5 * cos(PI / p8) * vec2(cos(PI / p8), sin(PI / p8)), l = normalize(dip - tip);
  return dot(f - tip, vec2(l.y, -l.x));
}
