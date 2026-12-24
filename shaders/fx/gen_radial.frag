//@ Radial gradient | Generate
//@p Palette | 0 9 4 | palette
//@p Repeat | 0.5 14 1.4 | number | 0.125 140
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Shape | 0 2 0 | choice: Circle, Square, Star
//@p Shift | 0 1 0 | number | 0 2
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = abs(C(uv) - C(vec2(p2, p3)));
  float r = p4 < 0.5 ? length(p) : p4 < 1.5 ? max(p.x, p.y) : pow(sqrt(p.x) + sqrt(p.y), 2.0) * 0.7;
  return vec4(palette(p0, 1.0 - abs(mod(r * p1 * 1.4 + p5, 2.0) - 1.0)), src(uv).a);
}
