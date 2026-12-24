//@ Quadtree | Stylize
//@p Largest block | 0.1 0.6 0.35 | number | 0.01 6
//@p Detail | 0.02 0.4 0.12 | number | 0.01 0.8
//@p Outline | 0 1 0.4
//@p Levels | 2 6 5 | int
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float s = p0; vec2 ct = p; vec4 c = src(uv);
  for (int k = 0; k < 6; k++) {
    if (float(k) >= p3) break; ct = (floor(p / s) + 0.5) * s; vec3 m = vec3(0.0), v = vec3(0.0);
    for (int j = 0; j < 9; j++) { vec2 o = (hash2(vec2(float(j), float(k) + 2.0)) - 0.5) * s; vec3 q = src(U(ct + o)).rgb; m += q / 9.0; v += q * q / 9.0; }
    c.rgb = m; v = abs(v - m * m); if (sqrt(v.r + v.g + v.b) < p1) break; if (float(k) < p3 - 1.0) s *= 0.5;
  }
  vec2 f = abs(p - (floor(p / s) + 0.5) * s) / s; float w = 1.3 / (s * R()); return vec4(c.rgb * (1.0 - p2 * smoothstep(0.5 - w, 0.5 - w * 0.4, max(f.x, f.y))), c.a);
}
