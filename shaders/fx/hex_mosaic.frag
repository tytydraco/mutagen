//@ Hexagon mosaic | Stylize
//@p Size | 0.01 0.25 0.05 | log | 0.001 1
//@p Grout | 0 0.5 0.06
//@p Grout brightness | 0 1 0
//@p Variation | 0 1 0.1 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) / p0, r = vec2(1.0, 1.7320508), h = r * 0.5;
  vec2 a = mod(p, r) - h, b = mod(p - h, r) - h, g = dot(a, a) < dot(b, b) ? a : b, id = p - g;
  vec2 q = abs(g); float d = max(dot(q, normalize(r)), q.x);
  vec4 c = src(U(id * p0));
  c.rgb *= 1.0 + (hash(floor(id * 4.0 + 0.5) + SEED) - 0.5) * p3;
  return vec4(mix(c.rgb, vec3(p2), smoothstep(0.5 - p1 * 0.5 - 0.02, 0.5 - p1 * 0.5 + 0.01, d)), c.a);
}
