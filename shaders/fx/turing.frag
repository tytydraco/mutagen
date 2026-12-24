//@ Turing pattern | Texture
//@p Pattern size | 0.003 0.03 0.008 | log | 0.003 0.3
//@p Follow image | 0 1 0.35 | number | 0 10
//@p Sharpness | 1 12 5 | number | 0.25 120
//@p Color | 0 1 0.5
//@blur 0 1
//@passes 14
#version 460 core
#define BLUR
#include "lib.glsl"

// Repeated blur and high-contrast difference, the classic GIMP recipe.
vec4 fx(vec2 uv) {
  vec4 c = src(uv), b = blr(uv);
  float d = (lum(c.rgb) - lum(b.rgb)) * p2 * 2.0 + 0.5 + (uPass.x < 0.5 ? (hash(uv * uRes.xy + SEED) - 0.5) * 0.3 : 0.0);
  vec3 v = c.rgb + (vec3(d) - lum(c.rgb)) * (1.0 - p1 * 0.5);
  return vec4(uPass.x > uPass.y - 1.5 ? mix(vec3(lum(v)), v, p3) : v, c.a);
}
