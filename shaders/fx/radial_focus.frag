//@ Radial focus | Blur and light
//@p Blur | 0.004 0.08 0.025 | number | 0.004 0.8
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Clear size | 0 0.8 0.2
//@p Falloff | 0.02 0.8 0.3 | number | 0.01 3.2
//@p Darken | 0 1 0.2
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float k = smoothstep(p3, p3 + p4, length(C(uv) - C(vec2(p1, p2)))); vec4 c = mix(src(uv), blr(uv), k);
  return vec4(c.rgb * (1.0 - k * p5), c.a);
}
