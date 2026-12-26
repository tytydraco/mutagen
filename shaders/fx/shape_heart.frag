//@ Heart | Generate
//@layer
//@p Color | E63965 | color
//@p Size | 0.02 2 0.7 | log | 0.01 6
//@p Stretch | 0.3 3 1 | log | 0.1 10
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
#version 460 core
#include "shape.glsl"

float sh(vec2 q) {
  vec2 h = vec2(abs(q.x) / p2, 0.06 * p1 - q.y) * 2.0 / p1;
  float y = h.y - sqrt(h.x + 0.0001) * 0.7;
  return sqrt(h.x * h.x + y * y) - 0.86;
}
