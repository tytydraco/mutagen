//@ Shadows and highlights | Color
//@p Shadows | -1 1 0.6 | number | -4 4
//@p Highlights | -1 1 -0.6 | number | -4 4
//@p Midpoint | 0.2 0.8 0.5
//@p Radius | 0.005 0.2 0.05 | log | 0.002 1
//@p Saturation | 0 2 1.1 | number | 0 20
//@blur 3 1
#version 460 core
#define BLUR
#include "lib.glsl"

// How bright the surroundings are decides which of the two applies.
vec4 fx(vec2 uv) {
  vec4 c = src(uv); float b = lum(blr(uv).rgb), l = lum(c.rgb);
  float k = p0 * (1.0 - smoothstep(0.0, p2, b)) + p1 * smoothstep(p2, 1.0, b);
  vec3 v = c.rgb * (pow(max(l, 1e-4), exp2(-k)) / max(l, 1e-4));
  // Dark pixels have little color to scale, so part of it is added instead.
  v = mix(v, pow(c.rgb, vec3(exp2(-k))), 0.6);
  return vec4(mix(vec3(lum(v)), v, p4), c.a);
}
