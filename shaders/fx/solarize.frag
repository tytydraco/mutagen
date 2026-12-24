//@ Solarize | Color
//@p Threshold | 0.1 0.9 0.5
//@p Softness | 0 0.5 0.1
//@p Boost | 0.5 2.5 1.4 | number | 0.25 25
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 k = smoothstep(vec3(p0 - p1 - 0.004), vec3(p0 + p1 + 0.004), c.rgb);
  return vec4(mix(c.rgb, 1.0 - c.rgb, k) * p2, c.a);
}
