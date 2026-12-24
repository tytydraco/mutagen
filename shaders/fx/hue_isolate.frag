//@ Isolate a hue | Color
//@p Hue | 0 1 0.02 | hue
//@p Width | 0.02 0.4 0.12 | number | 0.002 0.8
//@p Softness | 0.01 0.2 0.06
//@p Remaining color | 0 1 0
//@p Boost | 1 3 1.3 | number | 0.1 30
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 h = toHsv(c.rgb);
  float k = (1.0 - smoothstep(p1, p1 + p2, hueDist(h.x, p0))) * smoothstep(0.03, 0.15, h.y);
  return vec4(mix(vec3(lum(c.rgb)), c.rgb, mix(p3, p4, k)), c.a);
}
