//@ Arrow | Generate
//@layer
//@p Color | FF7F11 | color
//@p Length | 0.05 3 0.8 | log | 0.02 6
//@p Thickness | 0.005 0.5 0.1 | log | 0.002 2
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Head size | 0.05 1 0.3
#version 460 core
#include "shape.glsl"

float sh(vec2 q) {
  float half_ = p1 * 0.5, h = min(p8, p1);
  float head = max((abs(q.y) + (q.x - half_) * 0.7) / 1.22, half_ - h - q.x);
  return min(head, box(q + vec2(h * 0.5, 0.0), vec2(half_ - h * 0.5, p2 * 0.5)));
}
