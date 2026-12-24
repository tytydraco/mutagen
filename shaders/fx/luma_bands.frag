//@ Brightness bands | Color
//@p Bands | 2 20 7 | number | 0.2 200
//@p Edge darkness | 0 1 0.5
//@p Hue step | 0 0.5 0.08 | number | 0 1
//@p Phase | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float t = lum(c.rgb) * p0 + p3, f = fract(t);
  vec3 v = hueRot(c.rgb, floor(t) * p2 * TAU);
  return vec4(v * mix(1.0, smoothstep(0.0, 1.0, f) * 1.3, p1), c.a);
}
