//@ Zone colors | Color
//@p Zones | 3 9 5 | int | 3 90
//@p First hue | 0 1 0.65 | hue
//@p Hue travel | -2 2 0.7 | number | -20 20
//@p Saturation | 0 1 0.7 | number | 0 10
//@p Edge softness | 0 1 0.05
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float t = lum(c.rgb) * p0, i = floor(t);
  t = (i + smoothstep(0.5 - p4 * 0.5 - 0.01, 0.5 + p4 * 0.5 + 0.01, t - i)) / p0;
  return vec4(hsv(vec3(fract(p1 + t * p2), p3 * (1.0 - t * t * 0.6), 0.12 + 0.88 * t)), c.a);
}
