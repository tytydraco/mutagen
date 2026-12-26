//@ Cross | Generate
//@layer
//@p Color | D62839 | color
//@p Size | 0.02 2 0.7 | log | 0.01 6
//@p Stretch | 0.3 3 1 | log | 0.1 10
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Thickness | 0.02 1 0.3
#version 460 core
#include "shape.glsl"

float sh(vec2 q) {
  q.x /= p2; float r = p1 * 0.5;
  return min(box(q, vec2(r, r * p8)), box(q, vec2(r * p8, r)));
}
