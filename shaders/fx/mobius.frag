//@ Mobius lens | Distort
//@p X | -1 1 0.3 | number | -10 10
//@p Y | -1 1 0 | number | -10 10
//@p Rotation | 0 360 0 | deg
//@p Inversion | 0 1 0
#version 460 core
#include "lib.glsl"

vec2 cmul(vec2 a, vec2 b) { return vec2(a.x * b.x - a.y * b.y, a.x * b.y + a.y * b.x); }
vec2 cdiv(vec2 a, vec2 b) { return cmul(a, vec2(b.x, -b.y)) / max(dot(b, b), 1e-4); }
vec4 fx(vec2 uv) {
  vec2 z = C(uv) * 2.0, a = vec2(p0, p1) * 0.9;
  vec2 w = cdiv(z - a, vec2(1.0, 0.0) - cmul(vec2(a.x, -a.y), z));
  w = mix(w, w * 0.4 / max(dot(w, w), 0.01), p3);
  return src(U(rot(p2) * w * 0.5));
}
