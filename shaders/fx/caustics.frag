//@ Underwater light | Blur and light
//@p Scale | 1 20 5 | log | 0.1 200
//@p Strength | 0 2 0.8 | number | 0 20
//@p Refraction | 0 0.1 0.02 | number | 0 1
//@p Hue | 0 1 0.5 | hue
//@p Tint | 0 1 0.35
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * p0 + seed2(), i = p; float k = 1.0;
  for (int n = 0; n < 4; n++) { float t = SEED * 0.3 + float(n) * 1.7; i = p + vec2(cos(t - i.x) + sin(t + i.y), sin(t - i.y) + cos(t + i.x));
    k += 1.0 / length(vec2(p.x / (sin(i.x + t) + 0.001), p.y / (cos(i.y + t) + 0.001)) * 0.2 + 0.001) * 0.02; }
  k = pow(abs(sin(i.x) * cos(i.y)), 3.0); vec4 c = src(uv + L((vec2(sin(i.x), cos(i.y))) * p2 * 0.5));
  return vec4(c.rgb * mix(vec3(1.0), hsv(vec3(p3, 0.6, 1.0)), p4) * (0.8 + k * p1) + k * p1 * 0.25, c.a);
}
