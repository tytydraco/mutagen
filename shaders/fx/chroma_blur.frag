//@ Color bleed blur | Blur and light
//@p Radius | 0.003 0.12 0.03 | log
//@p Bleed | 0 1 1
//@p Saturation | 0.5 4 1.6
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 b = blr(uv).rgb; float l = lum(c.rgb);
  return vec4(l + mix(c.rgb - l, b - lum(b), p1) * p2, c.a);
}
