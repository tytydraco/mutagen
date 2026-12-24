//@ Light leak | Blur and light
//@p Hue | 0 1 0.04 | hue
//@p Hue spread | 0 0.4 0.12 | number | 0 4
//@p Strength | 0 1.5 0.8 | number | 0 15
//@p Size | 0.2 1.5 0.7 | number | 0.05 15
//@p Angle | 0 360 20 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec2 p = rot(-p4) * C(uv);
  float n = fbm(p * vec2(1.2, 2.2) + seed2());
  float k = smoothstep(0.7 - p3 * 0.7, 0.75, p.x + (n - 0.5) * 0.9);
  vec3 g = hsv(vec3(p0 + (n - 0.4) * p1 * 2.0, 0.85 - 0.6 * k * k, 1.0)) * k * p2;
  return vec4(1.0 - (1.0 - c.rgb) * (1.0 - sat3(g)), c.a);
}
