//@ Color exchange | Color
//@p From hue | 0 1 0.6 | hue
//@p To hue | 0 1 0.95 | hue
//@p Range | 0.03 0.5 0.15 | number | 0.03 1
//@p Saturation | 0 2 1.1 | number | 0 4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 h = toHsv(c.rgb);
  float k = 1.0 - smoothstep(p2 * 0.6, p2, hueDist(h.x, p0));
  vec3 v = hsv(vec3(fract(h.x + p1 - p0), sat1(h.y * p3), h.z));
  return vec4(mix(c.rgb, v, k), c.a);
}
