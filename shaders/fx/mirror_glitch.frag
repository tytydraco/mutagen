//@ Mirror strips | Glitch
//@p Strips | 2 40 10 | int | 2 400
//@p Chance | 0 1 0.6
//@p Zoom change | 0 1 0.3 | number | 0 10
//@p Angle | 0 180 0 | deg
//@p Hue change | 0 1 0 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p3) * C(uv); float t = (p.x + 1.0) * p0 * 0.5, i = floor(t); vec2 h = hash2(vec2(i, SEED));
  if (h.x < p1) { float m = (i + 0.5) * 2.0 / p0 - 1.0; p.x = 2.0 * m - p.x; p *= 1.0 + (h.y - 0.5) * p2 * 1.6; p.y += (h.y - 0.5) * p2; }
  vec4 c = src(U(rot(p3) * p)); return vec4(hueRot(c.rgb, h.x < p1 ? (h.y - 0.5) * p4 * TAU : 0.0), c.a);
}
