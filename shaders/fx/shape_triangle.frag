//@ Triangle | Generate
//@layer
//@p Color | F2B134 | color
//@p Width | 0.02 2 0.7 | log | 0.01 6
//@p Height | 0.02 2 0.6 | log | 0.01 6
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Tip | -1 2 0.5
#version 460 core
#include "shape.glsl"

// How far q is to the right of the line from a to b.
float side(vec2 q, vec2 a, vec2 b) { vec2 l = normalize(b - a); return dot(q - a, vec2(-l.y, l.x)); }
float sh(vec2 q) {
  vec2 l = vec2(-p1, p2) * 0.5, r = vec2(p1, p2) * 0.5, t = vec2((p8 - 0.5) * p1, -p2 * 0.5);
  return -min(min(side(q, l, t), side(q, t, r)), side(q, r, l));
}
