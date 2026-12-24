//@ Julia lens | Distort
//@p C real | -1 1 -0.4 | number | -10 10
//@p C imaginary | -1 1 0.6 | number | -10 10
//@p Steps | 1 8 3 | int
//@p Zoom | 0.3 3 1 | number | 0.03 30
//@p Source zoom | 0.2 2 0.6 | number | 0.02 20
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 z = C(uv) * 2.4 / p3;
  for (int i = 0; i < 8; i++) if (float(i) < p2 && dot(z, z) < 40.0) z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + uA.xy;
  return src(U(z / (1.0 + length(z) * 0.3) * p4));
}
