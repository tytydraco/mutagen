//@ Rainbow halo | Blur and light
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.4
//@p Radius | 0.05 1 0.35 | number | 0.025 1
//@p Width | 0.02 0.5 0.12 | number | 0.005 5
//@p Strength | 0 2 0.7 | number | 0 20
//@p Softness by noise | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = C(uv) - C(vec2(p0, p1)); float t = (length(p) - p2) / p3 + 0.5;
  float k = smoothstep(0.0, 0.3, t) * smoothstep(1.0, 0.7, t) * mix(1.0, fbm(p * 4.0 + seed2()) * 1.6, p5);
  return vec4(1.0 - (1.0 - c.rgb) * (1.0 - sat3(hsv(vec3(0.8 * (1.0 - sat1(t)), 0.75, 1.0)) * k * p4)), c.a);
}
