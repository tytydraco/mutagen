//@ Line | Generate
//@layer
//@p Color | FFFFFF | color
//@p Length | 0.02 3 0.8 | log | 0.01 6
//@p Thickness | 0.002 0.5 0.04 | log | 0.001 2
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Ends | 0 1 1 | choice: Flat, Round
#version 460 core
#include "shape.glsl"

float sh(vec2 q) {
  float t = p2 * 0.5;
  return p8 > 0.5 ? length(vec2(max(abs(q.x) - p1 * 0.5, 0.0), q.y)) - t : box(q, vec2(p1 * 0.5, t));
}
