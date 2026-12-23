//@ Square fractal | Generate
//@p Depth | 1 6 4 | int
//@p Rotation step | 0 90 0 | deg
//@p Hole size | 0.1 0.45 0.1667
//@p Palette | 0 9 3 | palette
//@p Zoom | 0.3 4 1 | log
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) / p4 + 0.5; float n = -1.0; for (int i = 0; i < 6; i++) if (float(i) < p0 && n < 0.0) { vec2 f = fract(p) - 0.5; if (max(abs(f.x), abs(f.y)) < p2) n = float(i); p = rot(p1) * f * 3.0 + 0.5; }
  return vec4(palette(p3, n < 0.0 ? 1.0 : n / p0 * 0.8), src(uv).a);
}
