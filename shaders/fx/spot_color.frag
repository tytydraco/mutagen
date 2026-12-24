//@ Two-ink print | Color
//@p Ink 1 | 0 1 0.96 | hue
//@p Ink 2 | 0 1 0.58 | hue
//@p Balance | 0 1 0.5
//@p Grain | 0 1 0.35 | number | 0 10
//@p Misregister | 0 0.03 0.005 | number | 0 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec4 e = src(uv + L(vec2(p4, p4 * 0.6)));
  float a = 1.0 - mix(c.r, lum(c.rgb), p2), b = 1.0 - mix(lum(e.rgb), e.b, p2);
  vec2 g = floor(C(uv) * 520.0) + 900.0;
  a = sat1(a + (hash(g + SEED) - 0.5) * p3); b = sat1(b + (hash(g + SEED + 50.0) - 0.5) * p3);
  return vec4(vec3(0.97, 0.95, 0.91) * mix(vec3(1.0), hsv(vec3(p0, 0.78, 1.0)), a) * mix(vec3(1.0), hsv(vec3(p1, 0.8, 0.85)), b), c.a);
}
