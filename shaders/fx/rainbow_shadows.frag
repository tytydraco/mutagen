//@ Hue by brightness | Color
//@p Spin | -3 3 1 | number | -30 30
//@p Offset | 0 360 0 | deg
//@p Added saturation | 0 1 0.35 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float l = lum(c.rgb);
  vec3 v = hueRot(c.rgb, l * p0 * TAU + p1);
  vec3 w = hsv(vec3(fract(l * p0 + p1 / TAU), 0.8, l));
  return vec4(mix(v, w, p2), c.a);
}
