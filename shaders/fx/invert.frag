//@ Invert | Color
//@p Red | 0 1 1
//@p Green | 0 1 1
//@p Blue | 0 1 1
//@p Keep hue | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = mix(c.rgb, 1.0 - c.rgb, uA.xyz);
  vec3 h = toHsv(c.rgb);
  return vec4(mix(v, hsv(vec3(h.xy, 1.0 - h.z)), p3), c.a);
}
