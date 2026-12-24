//@ CMYK print | Stylize
//@p Dot size | 0.004 0.06 0.012 | log | 0.0004 0.6
//@p Angle | 0 90 0 | deg
//@p Ink density | 0.5 1.6 1 | number | 0.05 16
//@p Misalignment | 0 0.03 0.004 | number | 0 0.3
//@p Paper | 0 1 0.3
#version 460 core
#include "lib.glsl"

float scr(vec2 uv, float a, vec4 ch, float n) {
  vec2 p = rot(a + p1) * (C(uv) + (hash2(vec2(n, SEED)) - 0.5) * p3) / p0, i = floor(p) + 0.5;
  vec3 c = src(U(rot(-a - p1) * i * p0)).rgb;
  float k = 1.0 - max(c.r, max(c.g, c.b));
  float v = dot(ch, vec4((1.0 - c - k) / max(1.0 - k, 0.01), k)) * p2;
  float aa = 1.0 / (p0 * R()), r = 0.74 * sqrt(max(v, 0.0));
  return (1.0 - smoothstep(r - aa, r + aa, length(p - i))) * step(0.02, v);
}
vec4 fx(vec2 uv) {
  float c = scr(uv, 0.262, vec4(1, 0, 0, 0), 1.0), m = scr(uv, 1.309, vec4(0, 1, 0, 0), 2.0);
  float y = scr(uv, 0.0, vec4(0, 0, 1, 0), 3.0), k = scr(uv, 0.785, vec4(0, 0, 0, 1), 4.0);
  vec3 v = mix(vec3(1.0), vec3(0.97, 0.93, 0.84), p4);
  v *= mix(vec3(1.0), vec3(0.0, 0.68, 0.94), c) * mix(vec3(1.0), vec3(0.93, 0.0, 0.55), m);
  v *= mix(vec3(1.0), vec3(1.0, 0.95, 0.0), y) * (1.0 - k * 0.9);
  return vec4(v, src(uv).a);
}
