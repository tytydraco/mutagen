//@ Isometric cubes | Stylize
//@p Size | 0.02 0.3 0.08 | log | 0.002 1.2
//@p Shading | 0 1 0.6 | number | 0 10
//@p Rotation | 0 60 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(p2) * C(uv) / p0, r = vec2(1.7320508, 3.0), h = r * 0.5, a = mod(p, r) - h, b = mod(p - h, r) - h, g = dot(a, a) < dot(b, b) ? a : b;
  vec4 c = src(U(rot(-p2) * (p - g) * p0)); float t = atan(g.x, -g.y) / TAU + 0.5, f = floor(fract(t + 0.5) * 3.0);
  float s = g.y < -abs(g.x) * 0.57735 ? 1.25 : g.x < 0.0 ? 0.85 : 0.5; return vec4(c.rgb * mix(1.0, s, p1), c.a);
}
