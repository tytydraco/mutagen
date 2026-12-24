//@ Mandelbrot | Generate
//@p Position X | -2 0.5 -0.745 | number | -2 1
//@p Position Y | -1.2 1.2 0.113 | number | -2.4 2.4
//@p Zoom | 0.4 300 12 | log | 0.04 3000
//@p Palette | 0 9 9 | palette
//@p Color cycles | 0.5 10 3 | number | 0.05 100
//@p Shape | 0 2 0 | choice: Mandelbrot, Burning ship, Tricorn
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 c = C(uv) * 3.0 / p2 + uA.xy, z = vec2(0.0); float n = 0.0, r = 0.0;
  for (int i = 0; i < 120; i++) if (r < 64.0) { if (p5 > 0.5 && p5 < 1.5) z = abs(z); if (p5 > 1.5) z.y = -z.y; z = vec2(z.x * z.x - z.y * z.y, 2.0 * z.x * z.y) + c; r = dot(z, z); n += 1.0; }
  float t = pow(max(n - log2(log2(max(r, 4.0))) + 1.0, 0.0) / 120.0, 0.5) * p4; return vec4(r < 64.0 ? vec3(0.02) : palette(p3, 1.0 - abs(mod(t, 2.0) - 1.0)), src(uv).a);
}
