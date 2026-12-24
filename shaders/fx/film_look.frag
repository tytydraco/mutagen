//@ Film look | Color
//@p Exposure | -1.5 1.5 0.2 | number | -1.5 3
//@p Contrast | 0.6 2 1.2 | number | 0.3 20
//@p Fade | 0 0.4 0.12
//@p Cross process | -1 1 0.35 | number | -10 10
//@p Bleach | 0 1 0.2
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 v = c.rgb * exp2(p0);
  v = v * (2.51 * v + 0.03) / (v * (2.43 * v + 0.59) + 0.14);
  v = pow(sat3(v), vec3(1.0 + p3 * 0.35, 1.0, 1.0 - p3 * 0.35));
  v = (v - 0.5) * p1 + 0.5;
  v = mix(v, mix(v, vec3(lum(v)), 0.7) * 1.1, p4);
  return vec4(mix(vec3(p2, p2 * 0.95, p2 * 1.15), vec3(1.0 - p2 * 0.3), sat3(v)), c.a);
}
