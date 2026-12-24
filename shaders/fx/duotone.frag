//@ Duotone | Color
//@p Dark hue | 0 1 0.7 | hue
//@p Light hue | 0 1 0.12 | hue
//@p Dark brightness | 0 0.6 0.2 | number | 0 6
//@p Light saturation | 0 1 0.5
//@p Contrast | 0.5 3 1.3 | number | 0.25 30
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float t = sat1((lum(c.rgb) - 0.5) * p4 + 0.5);
  return vec4(mix(hsv(vec3(p0, 0.85, p2)), hsv(vec3(p1, p3, 1.0)), t), c.a);
}
