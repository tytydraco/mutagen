//@ Crumpled paper | Texture
//@p Creases | 0 1 0.5
//@p Scale | 1 10 3 | log | 0.1 100
//@p Fibre | 0 1 0.3 | number | 0 10
//@p Yellowing | 0 1 0.2
#version 460 core
#include "lib.glsl"

float rdg(vec2 p) { float v = 0.0, a = 0.6; for (int i = 0; i < 4; i++) { v += a * abs(noise(p) * 2.0 - 1.0); p = rot(1.1) * p * 1.9 + 3.0; a *= 0.5; } return v; }
vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = C(uv) * p1 + seed2(); float e = 0.02;
  float h = rdg(p), s = (rdg(p + vec2(e, e)) - h) / e;
  vec3 v = c.rgb * (1.0 + s * p0 * 0.18) * (1.0 - (noise(C(uv) * 500.0) - 0.4) * p2 * 0.3);
  return vec4(v * mix(vec3(1.0), vec3(1.0, 0.9, 0.7), p3), c.a);
}
