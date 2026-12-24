//@ Split tone | Color
//@p Shadow hue | 0 1 0.6 | hue
//@p Shadow strength | 0 1 0.5 | number | 0 10
//@p Highlight hue | 0 1 0.1 | hue
//@p Highlight strength | 0 1 0.5 | number | 0 10
//@p Balance | 0.1 0.9 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float l = lum(c.rgb), h = smoothstep(p4 - 0.4, p4 + 0.4, l);
  vec3 v = c.rgb;
  v += (hsv(vec3(p0, 0.9, 1.0)) - 0.5) * p1 * (1.0 - h) * 0.6;
  v += (hsv(vec3(p2, 0.9, 1.0)) - 0.5) * p3 * h * 0.6;
  return vec4(v, c.a);
}
