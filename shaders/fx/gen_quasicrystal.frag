//@ Quasicrystal | Generate
//@p Symmetry | 3 15 7 | int
//@p Scale | 10 250 70 | log | 2 1000
//@p Bands | 0.2 6 1.6 | number | 0.02 60
//@p Phase | 0 360 0 | deg
//@p Rotation | 0 360 0 | deg
//@p Sharpness | 0 1 0
//@p Palette | 0 9 1 | palette
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
#version 460 core
#include "lib.glsl"

// Waves from evenly spread directions. The pattern never quite repeats.
vec4 fx(vec2 uv) {
  vec2 c = rot(p4) * (C(uv) - C(vec2(p7, p8))) * p1; float s = 0.0;
  for (int i = 0; i < 15; i++) if (float(i) < p0) {
    float a = float(i) * PI / p0; s += cos(dot(c, vec2(cos(a), sin(a))) + p3);
  }
  s = 0.5 + 0.5 * sin(s * p2);
  return vec4(palette(p6, mix(s, smoothstep(0.45, 0.55, s), p5)), src(uv).a);
}
