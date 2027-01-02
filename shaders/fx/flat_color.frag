//@ Flat color | Generate
//@p Color | F25C54 | color
//@p Hue | 0 360 0 | deg
//@p Saturation | -1 1 0
//@p Brightness | -1 1 0
#version 460 core
#include "lib.glsl"

// The sliders start from the chosen color, and at zero leave it exactly as is.
vec4 fx(vec2 uv) {
  vec3 c = toHsv(rgb(p0));
  c = hsv(vec3(fract(c.x + p1 / TAU), sat1(c.y + p2), sat1(c.z + p3)));
  return vec4(abs(p1) + abs(p2) + abs(p3) > 0.0 ? c : rgb(p0), src(uv).a);
}
