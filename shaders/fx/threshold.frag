//@ Threshold | Color
//@p Level | 0.05 0.95 0.5
//@p Softness | 0 0.4 0.03
//@p Per channel | 0 1 0
//@p Texture | 0 0.5 0 | number | 0 5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float t = p0 + (hash(floor(uv * uRes.xy)) - 0.5) * p3;
  vec3 v = mix(vec3(lum(c.rgb)), c.rgb, p2);
  return vec4(smoothstep(vec3(t - p1 - 0.004), vec3(t + p1 + 0.004), v), c.a);
}
