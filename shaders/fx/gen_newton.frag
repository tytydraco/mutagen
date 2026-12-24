//@ Newton fractal | Generate
//@p Roots | 3 7 3 | int | 3 70
//@p Zoom | 0.3 8 1 | log | 0.03 80
//@p Relaxation | 0.5 1.9 1 | number | 0.05 19
//@p Palette | 0 9 2 | palette
//@p Shading | 0 1 0.8 | number | 0 4
//@p Rotation | 0 360 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 z = rot(p5) * C(uv) * 3.0 / p1 + 1e-3; float n = 0.0, go = 1.0;
  for (int i = 0; i < 40; i++) if (go > 0.5) { float r = max(length(z), 1e-3), a = atan(z.y, z.x), m = pow(r, 1.0 - p0); vec2 w = vec2(cos(a * (1.0 - p0)), sin(a * (1.0 - p0))) * m, q = z - p2 / p0 * (z - w); if (length(q - z) < 0.002) go = 0.0; z = q; n += 1.0; }
  float k = fract(atan(z.y, z.x) / TAU + 1.0 + 0.5 / p0); return vec4(palette(p3, floor(k * p0) / (p0 - 1.0)) * (1.0 - p4 * sat1(n / 26.0)), src(uv).a);
}
