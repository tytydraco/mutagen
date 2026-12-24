//@ Cut out a shape | Layer
//@p Shape | 0 6 0 | choice: Circle, Rounded, Triangle, Star, Heart, Hexagon, Blob
//@p Size | 0.1 1.5 0.8 | number | 0.025 6
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Rotation | 0 360 0 | deg
//@p Edge softness | 0 1 0
//@p Stretch | 0.3 3 1 | log | 0.075 12
//@p Clear | 0 1 0 | choice: Outside, Inside
#version 460 core
#include "lib.glsl"

float fold(vec2 q, float n) { float s = TAU / n; return length(q) * cos(mod(atan(q.x, -q.y) + s * 0.5, s) - s * 0.5); }
vec4 fx(vec2 uv) {
  vec2 q = rot(-p4) * (C(uv) - C(vec2(p2, p3))) / p1; q.x /= p6; float r = length(q), d = r - 0.5, t = atan(q.x, -q.y);
  if (p0 > 0.5 && p0 < 1.5) { vec2 a = abs(q) - 0.38; d = length(max(a, 0.0)) + min(max(a.x, a.y), 0.0) - 0.08; }
  if (p0 > 1.5 && p0 < 2.5) d = fold(q, 3.0) - 0.27;
  if (p0 > 2.5 && p0 < 3.5) { float n = TAU / 5.0, b = abs(mod(t + n * 0.5, n) - n * 0.5); d = (r * (cos(b) + sin(b) * 1.9) - 0.5) * 0.45; }
  if (p0 > 3.5 && p0 < 4.5) { vec2 h = vec2(abs(q.x), -q.y + 0.05) * 1.9; d = (h.x * h.x + pow(h.y - sqrt(h.x) * 0.75, 2.0) - 0.7) * 0.3; }
  if (p0 > 4.5 && p0 < 5.5) d = fold(q, 6.0) - 0.43;
  if (p0 > 5.5) d = r - 0.32 - 0.26 * noise(q / max(r, 0.001) * 1.4 + seed2());
  float w = p5 * 0.25 + 1.0 / (R() * p1), k = smoothstep(-w, w, d); if (p7 > 0.5) k = 1.0 - k;
  vec4 c = src(uv); return vec4(c.rgb, c.a * (1.0 - k));
}
