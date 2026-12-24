//@ Small tiles | Distort
//@p Columns | 1 12 3 | int | 1 120
//@p Rows | 1 12 3 | int | 1 120
//@p Flip | 0 2 1 | choice: None, Mirror, Random
//@p Brick offset | 0 1 0
//@p Hue variation | 0 1 0 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 g = vec2(p0, p1), q = uv * g;
  q.x += mod(floor(q.y), 2.0) * p3 * 0.5;
  vec2 i = floor(q), f = fract(q);
  if (p2 > 1.5) f = mix(f, 1.0 - f, step(0.5, hash2(i + SEED)));
  else if (p2 > 0.5) f = mix(f, 1.0 - f, mod(i, 2.0));
  vec4 c = src(f);
  return vec4(hueRot(c.rgb, (hash(i + SEED + 9.0) - 0.5) * TAU * p4), c.a);
}
