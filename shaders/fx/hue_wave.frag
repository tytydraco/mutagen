//@ Hue wave | Color
//@p Waves | 0.5 8 2 | number | 0.05 80
//@p Strength | 0 1 0.35 | number | 0 10
//@p Angle | 0 360 30 | deg
//@p Phase | 0 360 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float w = sin((rot(-p2) * C(uv)).x * p0 * TAU + p3);
  return vec4(hueRot(c.rgb, w * p1 * PI), c.a);
}
