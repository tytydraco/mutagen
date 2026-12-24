//@ Spiral gradient | Generate
//@p Palette | 0 9 9 | palette
//@p Arms | 1 12 2 | int | 1 120
//@p Twist | -6 6 1.5 | number | -60 60
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) - C(vec2(p3, p4)); float t = fract(atan(p.y, p.x) / TAU * p1 + length(p) * p2);
  return vec4(palette(p0, 1.0 - abs(t * 2.0 - 1.0)), src(uv).a);
}
