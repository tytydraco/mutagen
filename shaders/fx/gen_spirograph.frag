//@ Spirograph | Generate
//@p Lobes | 2 14 5 | int | 2 140
//@p Depth | 0 1.5 0.6 | number | 0 15
//@p Layers | 1 16 9 | int | 1 160
//@p Layer twist | 0 30 6 | deg
//@p Line width | 0.5 6 1.6 | number | 0.125 60
//@p Palette | 0 9 9 | palette
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float a = atan(p.y, p.x), r = length(p), w = p4 / 700.0; vec3 v = vec3(0.0);
  for (int i = 0; i < 16; i++) if (float(i) < p2) {
    float f = (float(i) + 1.0) / p2, t = a * p0 + float(i) * p3 * p0;
    float d = abs(r - f * 0.42 * (1.0 + p1 * 0.5 * cos(t))) / sqrt(1.0 + pow(p0 * p1 * 0.5 * sin(t), 2.0));
    v += palette(p5, f) * (smoothstep(w + 1.5 / R(), w, d) + 0.25 * exp(-d * 90.0));
  }
  return vec4(v, src(uv).a);
}
