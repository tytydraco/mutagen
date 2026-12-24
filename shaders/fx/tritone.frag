//@ Tritone | Color
//@p Shadow hue | 0 1 0.65 | hue
//@p Middle hue | 0 1 0.95 | hue
//@p Highlight hue | 0 1 0.14 | hue
//@p Saturation | 0 1 0.75 | number | 0 10
//@p Middle point | 0.2 0.8 0.45
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float t = lum(c.rgb);
  vec3 a = hsv(vec3(p0, p3, 0.18)), b = hsv(vec3(p1, p3, 0.8)), d = hsv(vec3(p2, p3 * 0.5, 1.0));
  return vec4(t < p4 ? mix(a, b, t / p4) : mix(b, d, (t - p4) / (1.0 - p4)), c.a);
}
