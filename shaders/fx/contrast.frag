//@ Brightness and contrast | Color
//@p Brightness | -0.5 0.5 0
//@p Contrast | -0.8 2 0.4
//@p Pivot | 0.1 0.9 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  return vec4((c.rgb - p2) * (1.0 + p1) + p2 + p0, c.a);
}
