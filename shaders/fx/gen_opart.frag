//@ Op art | Generate
//@p Checks | 4 40 14 | number | 0.4 400
//@p Bulge | -1 1 0.7 | number | -10 10
//@p Bulge size | 0.1 1 0.45 | number | 0.05 10
//@p Swirl | -3 3 0 | number | -30 30
//@p Hue | 0 1 0 | hue
//@p Color | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float r = length(p) / p2, k = r < 1.0 ? sqrt(1.0 - r * r) : 0.0; p = rot(k * p3) * p * (1.0 - k * p1 * 0.75); vec2 s = sin(p * p0 * PI); float aa = p0 * 3.0 / R(), t = smoothstep(-aa, aa, s.x * s.y);
  return vec4(mix(hsv(vec3(p4, p5, 0.06 + p5 * 0.5)), vec3(0.97), t) * (1.0 - 0.35 * k * smoothstep(0.5, 1.0, r)), src(uv).a);
}
