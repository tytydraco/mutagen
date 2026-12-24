//@ Multiple exposure | Layer
//@p Second zoom | 0.4 3 1.6 | number | 0.04 30
//@p Second angle | 0 360 90 | deg
//@p Third zoom | 0.4 3 2.4 | number | 0.04 30
//@p Third angle | 0 360 200 | deg
//@p Mix | 0 2 0 | choice: Screen, Multiply, Difference
//@p Tint apart | 0 1 0.4
#version 460 core
#include "lib.glsl"

vec3 mx(vec3 a, vec3 b) {
  return p4 < 0.5 ? 1.0 - (1.0 - a) * (1.0 - b) : p4 < 1.5 ? a * b * 1.6 : abs(a - b);
}
vec4 fx(vec2 uv) {
  vec2 p = C(uv); vec4 a = src(uv);
  vec3 b = src(U(rot(p1) * p / p0)).rgb, c = src(U(rot(p3) * p / p2)).rgb;
  a.rgb = mix(a.rgb, a.rgb * vec3(1.1, 0.7, 0.6), p5);
  b = mix(b, b * vec3(0.6, 1.1, 0.7), p5); c = mix(c, c * vec3(0.6, 0.7, 1.2), p5);
  return vec4(p4 < 0.5 ? mx(mx(a.rgb * 0.75, b * 0.5), c * 0.4) : mx(mx(a.rgb, b), c), a.a);
}
