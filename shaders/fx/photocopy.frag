//@ Photocopy | Stylize
//@p Radius | 0.002 0.05 0.012 | number | 0.002 0.5
//@p Darkness | 0.5 8 3 | number | 0.5 80
//@p Black fill | 0 0.6 0.25
//@p Grit | 0 1 0.25
//@p Paper hue | 0 1 0.13 | hue
//@p Paper tint | 0 1 0.1
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float l = lum(c.rgb), b = lum(blr(uv).rgb);
  float k = smoothstep(0.0, 0.25 / p1, b - l - 0.01) + smoothstep(p2, p2 - 0.12, l);
  k = sat1(k + (hash(uv * uRes.xy + SEED) - 0.5) * p3 * 0.8);
  return vec4(mix(hsv(vec3(p4, p5, 0.98)), vec3(0.07), k), c.a);
}
