//@ Glass tiles | Distort
//@p Size | 0.015 0.4 0.09 | log | 0.0015 4
//@p Refraction | -1.5 1.5 0.6 | number | -15 15
//@p Rotation | 0 90 0 | deg
//@p Bevel light | 0 1 0.3 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(p2) * C(uv), f = fract(p / p0) - 0.5;
  vec2 q = p + f * p0 * p1 * (1.0 + dot(f, f) * 4.0);
  vec4 c = src(U(rot(-p2) * q));
  return vec4(c.rgb * (1.0 + (f.x + f.y) * -p3), c.a);
}
