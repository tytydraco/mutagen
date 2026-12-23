//@ Moire rings | Generate
//@p Rings | 5 120 40 | log
//@p Separation | 0 0.8 0.2
//@p Sources | 2 5 2 | int
//@p Sharpness | 0 1 0.6
//@p Palette | 0 9 7 | palette
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float v = 0.0;
  for (int i = 0; i < 5; i++) if (float(i) < p2) {
    float a = float(i) / p2 * TAU + SEED; v += sin(length(p - vec2(cos(a), sin(a)) * p1) * p0 * TAU * 0.5);
  }
  v = v / p2; v = mix(v * 0.5 + 0.5, smoothstep(-0.12, 0.12, v), p3); return vec4(palette(p4, v), src(uv).a);
}
