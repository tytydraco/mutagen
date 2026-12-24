//@ Limited palette | Color
//@p Palette | 0 9 2 | palette
//@p Colors | 2 10 5 | int | 2 100
//@p Match by | 0 1 0 | choice: Nearest color, Brightness
//@p Dither | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 v = c.rgb + (hash(floor(C(uv) * 380.0) + SEED) - 0.5) * p3 * 0.4, o = v; float m = 1e9;
  if (p2 > 0.5) return vec4(palette(p0, floor(sat1(lum(v)) * (p1 - 0.001)) / (p1 - 1.0)), c.a);
  for (int i = 0; i < 10; i++) if (float(i) < p1) {
    vec3 q = palette(p0, float(i) / (p1 - 1.0)); float d = dot(q - v, q - v); if (d < m) { m = d; o = q; }
  }
  return vec4(o, c.a);
}
