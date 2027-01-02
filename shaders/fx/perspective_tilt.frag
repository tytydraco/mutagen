//@ Perspective tilt | Distort
//@p Turn | -80 80 40 | deg
//@p Tilt | -80 80 -14 | deg
//@p Roll | -180 180 0 | deg
//@p Depth | 0.05 1 0.6
//@p Zoom | 0.3 3 0.9 | number | 0.15 12
//@p Move X | -1 1 0
//@p Move Y | -1 1 0
//@p Around it | 0 1 0 | choice: See-through, Mirrored
#version 460 core
#include "lib.glsl"

// Where the line of sight meets the turned picture.
vec4 fx(vec2 uv) {
  float far = 0.9 / p3, ct = cos(p0), st = sin(p0), cl = cos(p1), sl = sin(p1);
  vec3 x = vec3(ct, 0.0, st), y = vec3(-st * sl, cl, ct * sl), n = vec3(-st * cl, -sl, ct * cl);
  vec3 rd = vec3((C(uv) - vec2(p5, p6)) / p4, far); float k = dot(rd, n);
  if (abs(k) < 1e-4) return vec4(0.0);
  float t = far * n.z / k; if (t <= 0.0) return vec4(0.0);
  vec3 p = rd * t - vec3(0.0, 0.0, far); vec2 u = U(rot(-p2) * vec2(dot(p, x), dot(p, y)));
  vec2 e = min(u, 1.0 - u) * uRes.xy; vec4 c = src(u);
  if (p7 < 0.5) c.a *= sat1(min(e.x, e.y) + 0.5);
  return c;
}
