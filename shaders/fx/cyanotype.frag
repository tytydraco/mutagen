//@ Cyanotype | Color
//@p Depth | 0.5 2 1.1 | number | 0.05 20
//@p Paper warmth | 0 1 0.4
//@p Tea toning | 0 1 0
//@p Paper mottling | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float t = pow(lum(c.rgb), p0);
  t *= 1.0 - p3 * 0.25 * fbm(C(uv) * 6.0 + seed2());
  vec3 d = mix(vec3(0.02, 0.13, 0.32), vec3(0.17, 0.1, 0.06), p2), m = mix(vec3(0.16, 0.44, 0.68), vec3(0.6, 0.45, 0.3), p2);
  vec3 w = mix(vec3(0.95, 0.98, 1.0), vec3(1.0, 0.96, 0.87), p1);
  return vec4(t < 0.5 ? mix(d, m, t * 2.0) : mix(m, w, t * 2.0 - 1.0), c.a);
}
