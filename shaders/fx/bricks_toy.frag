//@ Toy bricks | Texture
//@p Size | 0.01 0.12 0.035 | log | 0.001 1.2
//@p Stud size | 0.2 0.45 0.32 | number | 0.02 0.9
//@p Relief | 0 1 0.6 | number | 0 10
//@p Color steps | 2 16 6 | int | 2 160
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0, i = floor(q) + 0.5, f = q - i; vec4 c = src(U(i * p0));
  c.rgb = floor(c.rgb * p3 + 0.5) / p3;
  float d = length(f), a = dot(normalize(f + 1e-4), vec2(-0.7, -0.7));
  float k = smoothstep(0.08, 0.0, abs(d - p1)) * a * 0.6 + smoothstep(p1, p1 - 0.06, d) * 0.12;
  k -= smoothstep(0.44, 0.5, max(abs(f.x), abs(f.y))) * 0.5;
  k -= smoothstep(p1 + 0.14, p1, length(f - 0.05)) * step(p1, d) * 0.25;
  return vec4(c.rgb * (1.0 + k * p2 * 1.4) + max(k, 0.0) * p2 * 0.15, c.a);
}
