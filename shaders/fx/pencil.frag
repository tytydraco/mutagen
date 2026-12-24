//@ Pencil sketch | Stylize
//@p Softness | 0.002 0.04 0.01
//@p Darkness | 0.5 4 1.6 | number | 0.05 40
//@p Stroke texture | 0 1 0.5
//@p Stroke angle | 0 180 50 | deg
//@p Color | 0 1 0
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float l = lum(c.rgb), b = 1.0 - lum(blr(uv).rgb);
  float d = pow(sat1(l / max(1.0 - b, 0.02)), p1 * 2.0);
  vec2 q = rot(-p3) * C(uv); float s = noise(vec2(q.x * 22.0, q.y * 420.0) + SEED);
  d *= 1.0 - p2 * (1.0 - l) * s * 0.9;
  return vec4(mix(vec3(d), 1.0 - (1.0 - c.rgb) * (1.0 - d * 0.6), p4) * vec3(1.0, 0.99, 0.97), c.a);
}
