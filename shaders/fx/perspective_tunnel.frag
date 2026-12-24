//@ Tunnel | Distort
//@p Depth | 0.05 1.5 0.3 | number | 0.025 15
//@p Spin | -2 2 0.3 | number | -20 20
//@p Repeats | 1 8 2 | int | 1 80
//@p Fog | 0 1 0.5
//@p Shape | 0 1 0 | choice: Round, Square
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv);
  float r = p4 < 0.5 ? length(p) : max(abs(p.x), abs(p.y));
  float z = p0 / max(r, 0.002);
  vec4 c = src(vec2((atan(p.y, p.x) / TAU + 0.5) * p2 * 2.0 + z * p1, z + SEED * 0.01));
  return vec4(c.rgb * mix(1.0, smoothstep(0.0, 0.35, r), p3), c.a);
}
