//@ Clarity | Blur and light
//@p Radius | 0.01 0.15 0.05 | number | 0.005 1.5
//@p Amount | -1 3 1 | number | -10 30
//@p Midtones only | 0 1 0.6
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float l = lum(c.rgb), d = l - lum(blr(uv).rgb);
  float m = mix(1.0, 1.0 - pow(abs(l * 2.0 - 1.0), 2.0), p2);
  return vec4(c.rgb * (l + d * p1 * m) / max(l, 0.02), c.a);
}
