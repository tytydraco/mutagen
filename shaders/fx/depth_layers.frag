//@ Paper cut layers | Layer
//@p Layers | 2 10 5 | int | 2 100
//@p Shadow | 0 1 0.6
//@p Distance | 0 0.06 0.018 | number | 0 0.6
//@p Smoothness | 0.002 0.04 0.012 | number | 0.002 0.4
//@p Palette | 0 9 5 | palette
//@p Original colors | 0 1 0
//@blur 3 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float i = floor(lum(blr(uv).rgb) * p0 * 0.999), s = 0.0;
  for (int k = 0; k < 8; k++) { float t = (float(k) + 0.5) / 8.0; s += step(i + 0.5, floor(lum(blr(uv - L(vec2(0.6, 0.8) * p2 * t * 2.0)).rgb) * p0 * 0.999)) * (1.0 - t); }
  vec3 v = mix(palette(p4, i / max(p0 - 1.0, 1.0)), blr(uv).rgb, p5) * (0.96 + 0.06 * noise(C(uv) * 400.0)); return vec4(v * (1.0 - s / 4.0 * p1 * 0.8), c.a);
}
