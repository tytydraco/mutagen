//@ Moon | Generate
//@layer
//@p Color | F1E9C6 | color
//@p Size | 0.02 2 0.7 | log | 0.01 6
//@p Stretch | 0.3 3 1 | log | 0.1 10
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Fullness | 0.05 0.95 0.4
#version 460 core
#include "shape.glsl"

float sh(vec2 q) {
  q.x /= p2; float r = p1 * 0.5;
  return max(length(q) - r, r - length(q - vec2(p8 * p1, 0.0)));
}
