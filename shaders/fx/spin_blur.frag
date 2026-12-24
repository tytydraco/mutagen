//@ Spin blur | Blur and light
//@p Angle | 2 180 25 | deg | 1 1800
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Twist | -2 2 0 | number | -20 20
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 o = C(vec2(p1, p2)), p = C(uv) - o;
  float j = hash(uv * uRes.xy) / 32.0, r = length(p);
  vec4 a = vec4(0.0);
  for (int i = 0; i < 32; i++) {
    float t = float(i) / 32.0 + j - 0.5;
    a += src(U(rot(t * p0) * p * (1.0 + t * p3 * 0.4) + o));
  }
  return a / 32.0;
}
