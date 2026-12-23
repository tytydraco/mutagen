//@ LED wall | Stylize
//@p Light size | 0.006 0.08 0.018 | log
//@p Bulb size | 0.2 1 0.7
//@p Glow | 0 1 0.4
//@p Brightness | 0.5 3 1.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0, i = floor(q) + 0.5; float d = length(q - i) * 2.0; vec4 c = src(U(i * p0));
  return vec4(c.rgb * p3 * (smoothstep(p1, p1 - 0.2, d) + p2 * 0.5 * exp(-d * 1.5)), c.a);
}
