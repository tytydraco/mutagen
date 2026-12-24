//@ Picture in a shape | Layer
//@p Shape | 0 5 0 | choice: Circle, Square, Triangle, Star, Heart, Hexagon
//@p Size | 0.1 1 0.6 | number | 0.1 2
//@p Rotation | 0 360 0 | deg
//@p Inside zoom | 0.3 4 1.6 | number | 0.03 40
//@p Inside hue | 0 360 180 | deg
//@p Repeat | 1 8 1 | int | 1 80
//@p Outside darkness | 0 1 0.2
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = rot(-p2) * C(uv); if (p5 > 1.5) q = (fract(q * p5 * 0.7 + 0.5) - 0.5) / 0.7; else q *= 1.0; q /= p1; vec2 a = abs(q); float d, t = atan(q.x, -q.y), r = length(q);
  if (p0 < 0.5) d = r - 0.5; else if (p0 < 1.5) d = max(a.x, a.y) - 0.42; else if (p0 < 2.5) d = r * cos(mod(t + PI / 3.0, TAU / 3.0) - PI / 3.0) - 0.28;
  else if (p0 < 3.5) { float n = TAU / 5.0, b = abs(mod(t + n * 0.5, n) - n * 0.5); d = r * (cos(b) + sin(b) * 1.9) - 0.5; }
  else if (p0 < 4.5) { vec2 h = vec2(a.x, -q.y + 0.05) * 1.9; d = h.x * h.x + pow(h.y - sqrt(h.x) * 0.75, 2.0) - 0.7; } else d = max(a.x * 0.866 + a.y * 0.5, a.y) - 0.45;
  float k = smoothstep(0.006, -0.006, d); vec4 c = src(uv), i = src(U(C(uv) / p3)); return vec4(mix(c.rgb * (1.0 - p6), hueRot(i.rgb, p4), k), c.a);
}
