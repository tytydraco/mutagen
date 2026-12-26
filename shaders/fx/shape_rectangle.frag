//@ Rectangle | Generate
//@layer
//@p Color | 2A9D8F | color
//@p Width | 0.02 2 0.7 | log | 0.01 6
//@p Height | 0.02 2 0.5 | log | 0.01 6
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Round corners | 0 1 0
#version 460 core
#include "shape.glsl"

float sh(vec2 q) {
  vec2 b = vec2(p1, p2) * 0.5; float r = p8 * min(b.x, b.y);
  return box(q, b - r) - r;
}
