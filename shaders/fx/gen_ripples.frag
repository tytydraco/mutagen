//@ Raindrop ripples | Generate
//@p Drops | 1 12 6 | int
//@p Wavelength | 0.01 0.2 0.05 | log | 0.001 2
//@p Fade | 0 8 3 | number | 0 80
//@p Palette | 0 9 1 | palette
//@p Sharpness | 0 1 0.3 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float v = 0.0; for (int i = 0; i < 12; i++) if (float(i) < p0) { vec2 h = C(hash2(vec2(float(i), SEED))); float d = length(p - h); v += sin(d / p1 * TAU) * exp(-d * p2); }
  v = 0.5 + 0.5 * v / (1.0 + abs(v)) * 1.6; return vec4(palette(p3, mix(sat1(v), smoothstep(0.45, 0.55, v), p4)), src(uv).a);
}
