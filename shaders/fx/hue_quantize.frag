//@ Quantize hues | Color
//@p Hues | 2 12 4 | int | 2 120
//@p Offset | 0 1 0 | hue
//@p Saturation | 0 2 1.3 | number | 0 8
//@p Brightness steps | 2 16 8 | int | 2 160
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 h = toHsv(c.rgb);
  h.x = fract(floor(fract(h.x - p1) * p0 + 0.5) / p0 + p1);
  h.y = sat1(h.y * p2);
  h.z = floor(h.z * p3 + 0.5) / p3;
  return vec4(hsv(h), c.a);
}
