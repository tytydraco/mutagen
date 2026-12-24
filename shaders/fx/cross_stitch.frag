//@ Cross stitch | Stylize
//@p Stitch size | 0.008 0.08 0.02 | log | 0.0008 0.8
//@p Thread width | 0.1 0.6 0.32
//@p Fabric brightness | 0 1 0.9
//@p Color steps | 2 16 7 | int | 2 160
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0, i = floor(q) + 0.5, f = q - i; vec4 c = src(U(i * p0)); c.rgb = floor(c.rgb * p3 + 0.5) / p3;
  float a = abs(f.x + f.y) * 0.707, b = abs(f.x - f.y) * 0.707, m = max(abs(f.x), abs(f.y)), w = p1 * 0.5;
  float s = min(a, b) < w && m < 0.46 ? 1.0 - 0.6 * pow(min(a, b) / w, 2.0) - (b < w && a > w ? 0.0 : 0.12) : 0.0;
  float t = p2 * (0.92 + 0.08 * sin(q.x * 25.0) * sin(q.y * 25.0)); return vec4(s > 0.0 ? c.rgb * (0.35 + s * 0.75) : vec3(t), c.a);
}
