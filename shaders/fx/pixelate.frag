//@ Pixelate | Stylize
//@p Size | 0.005 0.2 0.03 | log | 0.00125 2
//@p Shape | 0 2 0 | choice: Square, Tall, Diamond
//@p Bevel | 0 1 0 | number | 0 10
//@p Color steps | 2 32 32 | int | 2 128
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), s = p1 > 0.5 && p1 < 1.5 ? vec2(1.0, 2.5) : vec2(1.0);
  if (p1 > 1.5) p = rot(PI / 4.0) * p;
  vec2 g = p / (p0 * s), i = floor(g) + 0.5, f = abs(fract(g) - 0.5) * 2.0, q = i * p0 * s;
  if (p1 > 1.5) q = rot(-PI / 4.0) * q;
  vec4 c = vec4(0.0);
  for (int k = 0; k < 4; k++) c += src(U(q + (hash2(vec2(float(k), 3.0)) - 0.5) * p0 * 0.6)) / 4.0;
  c.rgb = floor(c.rgb * (p3 - 1.0) + 0.5) / (p3 - 1.0);
  return vec4(c.rgb * (1.0 - p2 * smoothstep(0.7, 1.0, max(f.x, f.y))), c.a);
}
