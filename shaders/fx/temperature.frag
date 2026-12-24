//@ Temperature and tint | Color
//@p Temperature | -1 1 0.4 | number | -10 10
//@p Tint | -1 1 0 | number | -10 4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec3 m = vec3(1.0 + p0 * 0.35 + p1 * 0.12, 1.0 - p1 * 0.28, 1.0 - p0 * 0.35 + p1 * 0.12);
  vec3 v = c.rgb * m;
  return vec4(v * lum(c.rgb) / max(lum(v), 0.001), c.a);
}
