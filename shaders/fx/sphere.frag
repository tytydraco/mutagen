//@ Glass sphere | Distort
//@p Radius | 0.1 0.8 0.38 | number | 0.05 8
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Refraction | -1 1 0.6 | number | -10 10
//@p Outside darkness | 0 1 0.2
//@p Shine | 0 1 0.6 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 o = C(vec2(p1, p2)), p = (C(uv) - o) / p0; float r = dot(p, p);
  if (r > 1.0) { vec4 c = src(uv); return vec4(c.rgb * (1.0 - p4), c.a); }
  float z = sqrt(1.0 - r); vec4 c = src(U(o + p * p0 * mix(1.0, p3 > 0.0 ? -0.9 : 2.0 - z, abs(p3) * (p3 > 0.0 ? 1.0 : 1.0))));
  vec3 n = vec3(p, z); float s = pow(max(dot(n, normalize(vec3(-0.5, -0.6, 0.7))), 0.0), 40.0);
  return vec4(c.rgb * (0.55 + 0.45 * z) + s * p5 + pow(1.0 - z, 3.0) * p5 * 0.4, c.a);
}
