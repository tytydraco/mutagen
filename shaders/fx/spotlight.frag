//@ Spotlights | Blur and light
//@p Lights | 1 5 2 | int
//@p Size | 0.1 1 0.4 | number | 0.025 10
//@p Ambient | 0 1 0.25
//@p Hue | 0 1 0.1 | hue
//@p Hue spread | 0 1 0.4 | number | 0 10
//@p Strength | 0.5 3 1.5 | number | 0.05 30
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 l = vec3(p2);
  for (int i = 0; i < 5; i++) if (float(i) < p0) {
    vec2 h = hash2(vec2(float(i) * 3.1, SEED)); float d = length(C(uv) - C(0.15 + 0.7 * h)) / p1;
    l += hsv(vec3(fract(p3 + (float(i) / 5.0 - 0.2) * p4), 0.55, 1.0)) * exp(-d * d * 2.5) * p5;
  }
  return vec4(c.rgb * l, c.a);
}
