//@ Spiral line | Stylize
//@p Line spacing | 0.006 0.06 0.016 | log | 0.0006 0.6
//@p Contrast | 0.5 2 1.1 | number | 0.05 20
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Shape | 0 2 0 | choice: Spiral, Circles, Hexagon
//@p Color | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) - C(vec2(p2, p3)); float r = length(p), a = atan(p.y, p.x) / TAU;
  if (p4 > 1.5) { vec2 q = abs(p); r = max(q.x * 0.866 + q.y * 0.5, q.y); }
  float t = abs(fract(r / p0 + (p4 < 0.5 ? a : 0.0)) - 0.5) * 2.0; vec4 c = src(uv); float l = sat1((lum(c.rgb) - 0.5) * p1 + 0.5), aa = 2.0 / (p0 * R());
  float k = smoothstep(1.0 - l - aa, 1.0 - l + aa, t + 0.02); return vec4(mix(mix(vec3(0.05), c.rgb * 0.8, p5), vec3(0.97), k), c.a);
}
