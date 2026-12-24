//@ Linear gradient | Generate
//@p Palette | 0 9 0 | palette
//@p Angle | 0 360 90 | deg
//@p Repeat | 0.5 12 1 | number | 0.125 120
//@p Shift | 0 1 0 | number | 0 2
//@p Hard edges | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float t = ((rot(-p1) * C(uv)).x + 0.5) * p2 + p3; t = 1.0 - abs(mod(t, 2.0) - 1.0);
  return vec4(palette(p0, mix(t, floor(t * 6.0) / 5.0, p4)), src(uv).a);
}
