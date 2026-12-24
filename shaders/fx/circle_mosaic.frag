//@ Nested circles | Stylize
//@p Size | 0.02 0.3 0.08 | log | 0.015 3
//@p Rings | 1 5 3 | int | 1 50
//@p Color contrast | 0 1 0.4 | number | 0 10
//@p Background | 0 1 0.05
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0, i = floor(q) + 0.5; float d = length(q - i) * 2.0, n = floor(d * p1), aa = 3.0 / (p0 * R()); vec4 c = src(U(i * p0));
  vec3 v = hueRot(c.rgb, (n + floor(hash(i + SEED) * 3.0)) * p2 * 2.0) * (1.0 + (mod(n, 2.0) - 0.5) * p2); return vec4(mix(v, vec3(p3), smoothstep(1.0 - aa, 1.0, d)), c.a);
}
