//@ Colorize | Color
//@p Hue | 0 1 0.55 | hue
//@p Saturation | 0 1 0.6 | number | 0 10
//@p Lightness | -0.5 0.5 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float l = sat1(lum(c.rgb) + p2);
  vec3 h = hsv(vec3(p0, 1.0, 1.0));
  vec3 v = l < 0.5 ? h * l * 2.0 : mix(h, vec3(1.0), l * 2.0 - 1.0);
  return vec4(mix(vec3(l), v, p1), c.a);
}
