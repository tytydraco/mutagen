//@ Ring | Generate
//@layer
//@p Color | 48BFE3 | color
//@p Size | 0.02 2 0.7 | log | 0.01 6
//@p Stretch | 0.3 3 1 | log | 0.1 10
//@p Center X | -0.25 1.25 0.5
//@p Center Y | -0.25 1.25 0.5
//@p Rotation | 0 360 0 | deg
//@p Outline | 0 1 0
//@p Edge softness | 0 1 0
//@p Thickness | 0.01 1 0.25
//@p Sweep | 1 360 360 | deg
#version 460 core
#include "shape.glsl"

float sh(vec2 q) {
  q.x /= p2; float t = p8 * p1 * 0.25, d = abs(length(q) - p1 * 0.5 + t) - t;
  // The part left out is a wedge around straight down.
  float a = abs(atan(q.x, -q.y)) - p9 * 0.5;
  return p9 > 6.28 ? d : max(d, length(q) * sin(clamp(a, -PI * 0.5, PI * 0.5)));
}
