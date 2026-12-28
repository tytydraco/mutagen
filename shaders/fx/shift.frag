//@ Shift | Distort
//@p Amount | 0 0.3 0.03 | number | 0 4
//@p Direction | 0 1 0 | choice: Sideways, Up and down
//@p Row size | 0.0005 0.05 0.001 | log | 0.0002 0.5
//@p Edges | 0 2 0 | choice: Smear, Wrap, Mirror
#version 460 core
#include "lib.glsl"

// Slides every row of pixels, or column, by a random distance.
vec4 fx(vec2 uv) {
  vec2 p = uv * uRes.xy;
  float row = floor((p1 < 0.5 ? p.y : p.x) / max(p2 * R(), 1.0));
  float s = (hash(vec2(row, SEED + 3.0)) * 2.0 - 1.0) * p0;
  vec2 q = uv + L(p1 < 0.5 ? vec2(s, 0.0) : vec2(0.0, s));
  // Half a pixel in, or smearing would blend with the other side.
  if (p3 < 0.5) q = clamp(q, 0.5 * px(), 1.0 - 0.5 * px());
  if (p3 > 0.5 && p3 < 1.5) q = fract(q);
  return src(q);
}
