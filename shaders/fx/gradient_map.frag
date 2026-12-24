//@ Gradient map | Color
//@p Palette | 0 9 0 | palette
//@p Repeat | 0.5 5 1 | number | 0.05 50
//@p Shift | 0 1 0 | number | 0 2
//@p Reverse | 0 1 0 | choice: No, Yes
//@p Keep original | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float t = lum(c.rgb);
  t = p3 > 0.5 ? 1.0 - t : t;
  t = t * p1 + p2;
  t = 1.0 - abs(mod(t, 2.0) - 1.0);
  return vec4(mix(palette(p0, t), c.rgb, p4), c.a);
}
