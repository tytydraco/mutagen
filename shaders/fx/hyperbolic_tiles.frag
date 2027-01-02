//@ Hyperbolic tiles | Distort
//@p Corners | 3 9 5 | int
//@p Tiles at a corner | 3 9 4 | int
//@p Size | 0.3 3 0.96 | number | 0.15 12
//@p Rotation | 0 360 0 | deg
//@p Drift | 0 0.9 0
//@p Source zoom | 0.3 3 0.8 | number | 0.03 12
//@p Source X | 0 1 0.5
//@p Source Y | 0 1 0.5
//@p Alternate hue | 0 360 120 | deg
//@p Around it | 0 2 0 | choice: Dark, See-through, Original
#version 460 core
#include "lib.glsl"

// Mirrors the disc into one tile, over and over, as in Escher's Circle Limit.
vec4 fx(vec2 uv) {
  vec2 z = rot(p3) * C(uv) * 2.0 / p2; vec4 o = src(uv);
  if (dot(z, z) >= 1.0) return p9 < 0.5 ? vec4(0.03, 0.03, 0.05, o.a) : p9 < 1.5 ? vec4(0.0) : o;
  vec2 a = vec2(p4, 0.0), num = z + a, den = vec2(1.0 + p4 * z.x, p4 * z.y);
  z = vec2(dot(num, den), num.y * den.x - num.x * den.y) / dot(den, den);
  // Fewer tiles than this at a corner would be flat, or a ball.
  float q = max(p1, floor(4.0 / (p0 - 2.0)) + 3.0), cq = cos(PI / q), sp = sin(PI / p0), s = TAU / p0;
  float d = cq / sqrt(cq * cq - sp * sp), r = d * d - 1.0, n = 0.0;
  for (int i = 0; i < 40; i++) {
    float t = mod(atan(z.y, z.x) + s * 0.5, s) - s * 0.5; z = length(z) * vec2(cos(t), abs(sin(t)));
    vec2 w = z - vec2(d, 0.0); float k = dot(w, w);
    if (k >= r) break;
    z = vec2(d, 0.0) + w * r / k; n += 1.0;
  }
  vec4 c = src(vec2(p6, p7) + L(z) / p5 * 0.6);
  return vec4(mod(n, 2.0) > 0.5 ? c.rgb : sat3(hueRot(c.rgb, p8)), c.a);
}
