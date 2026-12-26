//@ Polygon | Generate
//@layer
//@p Color | 5B6EE1 | color
//@p Size | 0.02 2 0.7 | log | 0.01 6
//@p Stretch | 0.3 3 1 | log | 0.1 10
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Sides | 3 12 6 | int
#version 460 core
#include "shape.glsl"

float sh(vec2 q) { return fold(vec2(q.x / p2, q.y), p8).x - p1 * 0.5 * cos(PI / p8); }
