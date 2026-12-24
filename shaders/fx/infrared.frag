//@ Infrared | Color
//@p Strength | 0 1 1 | number | 0 10
//@p Foliage hue | 0 1 0.95 | hue
//@p Sky darkness | 0 1 0.6
//@p Glow | 0.5 2 1.2 | number | 0.05 20
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float ir = sat1((c.g * 1.6 + c.r * 0.5 - c.b * 0.9) * p3);
  vec3 v = mix(vec3(ir), hsv(vec3(p1, 0.7, 1.0)) * ir, sat1((c.g - max(c.b, c.r * 0.8)) * 6.0));
  v *= 1.0 - p2 * sat1((c.b - c.r) * 2.0);
  return vec4(mix(c.rgb, v, p0), c.a);
}
