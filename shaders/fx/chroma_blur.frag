//@ Color bleed blur | Blur and light
//@p Radius | 0.003 0.12 0.03 | log | 0.003 1.2
//@p Bleed | 0 1 1 | number | 0 10
//@p Saturation | 0.5 4 1.6 | number | 0.05 40
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 b = blr(uv).rgb; float l = lum(c.rgb);
  return vec4(l + mix(c.rgb - l, b - lum(b), p1) * p2, c.a);
}
