//@ Lens blur | Blur and light
//@p Radius | 0.003 0.08 0.025 | number | 0.003 0.8
//@p Highlight pop | 0 8 3 | number | 0 80
//@p Blades | 0 8 6 | int
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 a = vec4(0.0); float w = 0.0;
  for (int i = 0; i < 64; i++) {
    float r = sqrt((float(i) + 0.5) / 64.0), t = float(i) * 2.39996;
    float n = max(p2, 3.0), s = p2 < 2.5 ? 1.0 : cos(PI / n) / cos(mod(t, TAU / n) - PI / n);
    vec4 c = src(uv + L(vec2(cos(t), sin(t)) * r * s * p0));
    float k = 1.0 + p1 * pow(lum(c.rgb), 4.0) * 4.0;
    a += c * k; w += k;
  }
  return a / w;
}
