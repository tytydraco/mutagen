//@ God rays | Blur and light
//@p Center X | -0.2 1.2 0.5
//@p Center Y | -0.2 1.2 0.15
//@p Length | 0.2 1 0.7 | number | 0.02 10
//@p Threshold | 0 0.9 0.5
//@p Strength | 0 3 1.3 | number | 0 30
//@p Hue | 0 1 0.12 | hue
//@p Tint | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  vec2 o = vec2(p0, p1);
  float a = 0.0, j = hash(uv * uRes.xy);
  for (int i = 0; i < 40; i++) {
    float t = (float(i) + j) / 40.0;
    a += smoothstep(p3, p3 + 0.3, lum(src(uv + (o - uv) * t * p2).rgb)) * (1.0 - t);
  }
  return vec4(c.rgb + a / 32.0 * p4 * 0.7 * mix(vec3(1.0), hsv(vec3(p5, 0.8, 1.1)), p6), c.a);
}
