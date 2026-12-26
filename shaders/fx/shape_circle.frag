//@ Circle | Generate
//@layer
//@p Color | F25C54 | color
//@p Size | 0.02 2 0.6 | log | 0.01 6
//@p Stretch | 0.3 3 1 | log | 0.1 10
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
#version 460 core
#include "shape.glsl"

float sh(vec2 q) { return length(vec2(q.x / p2, q.y)) - p1 * 0.5; }
