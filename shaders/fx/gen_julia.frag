//@ Julia fractal | Generate
//@p C real | -1 0.5 -0.74 | number | -10 5
//@p C imaginary | -0.8 0.8 0.18 | number | -8 8
//@p Zoom | 0.5 12 1 | log | 0.05 120
//@p Palette | 0 9 9 | palette
//@p Color cycles | 0.5 8 2 | number | 0.05 80
//@p Rotation | 0 360 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 z = rot(p5) * C(uv) * 2.8 / p2; float n = 0.0, r = 0.0;
  for (int i = 0; i < 80; i++) { if (r < 64.0) { z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + uA.xy; r = dot(z, z); n += 1.0; } }
  float s = r < 64.0 ? 0.0 : n - log2(log2(r)) + 2.0;
  float t = pow(s / 80.0, 0.5) * p4; return vec4(palette(p3, 1.0 - abs(mod(t, 2.0) - 1.0)) * (r < 64.0 ? 0.3 : 1.0), src(uv).a);
}
