//@ Rotated rings | Distort
//@p Rings | 2 40 9 | int | 2 400
//@p Rotation | 0 180 40 | deg
//@p Pattern | 0 2 0 | choice: Random, Alternate, Spiral
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Edge shadow | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 o = C(vec2(p3, p4)), p = C(uv) - o; float t = length(p) * p0 * 1.4, i = floor(t);
  float a = p2 < 0.5 ? hash1(i + SEED) * 2.0 - 1.0 : p2 < 1.5 ? mod(i, 2.0) * 2.0 - 1.0 : i / 4.0;
  vec4 c = src(U(rot(a * p1) * p + o)); return vec4(c.rgb * (1.0 - p5 * pow(fract(t), 6.0)), c.a);
}
