//@ Fade out | Layer
//@p Shape | 0 3 0 | choice: To one side, To both sides, To the edges, From the middle
//@p Angle | 0 360 90 | deg
//@p Start | 0 1 0.4
//@p Length | 0.02 1 0.5
//@p Break up | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float x = (rot(-p1) * p).x, t = x + 0.5;
  if (p0 > 0.5 && p0 < 1.5) t = abs(x) * 2.0;
  if (p0 > 1.5) t = length(uv - 0.5) * 1.6;
  if (p0 > 2.5) t = 1.0 - t;
  float k = sat1((t - p2) / p3); k = k * k * (3.0 - 2.0 * k);
  k = mix(k, step(hash(floor(p * 300.0) + SEED) + 0.0001, k), p4);
  vec4 c = src(uv); return vec4(c.rgb, c.a * (1.0 - k));
}
