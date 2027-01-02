//@ Edge ripples | Stylize
//@p Level | 0.1 0.9 0.45
//@p Spacing | 0.006 0.12 0.027 | log | 0.002 1
//@p Reach | 0.03 0.7 0.4 | number | 0.01 1.5
//@p Line width | 0.05 1 0.6
//@p Palette | 0 9 2 | palette
//@p Color cycles | 0.2 8 1.6 | number | 0.02 80
//@p Shift | 0 360 0 | deg
//@p Smoothness | 0.002 0.05 0.008 | log | 0.002 0.3
//@p Keep original | 0 1 0
//@blur 7 1
#version 460 core
#define BLUR
#include "lib.glsl"

float side(vec2 u) { return step(p0, lum(blr(u).rgb)); }

// The distance to where bright meets dark, felt out in all directions.
vec4 fx(vec2 uv) {
  vec4 o = src(uv); float s = side(uv), d = p2;
  for (int i = 0; i < 24; i++) {
    float a = (float(i) + 0.5) * TAU / 24.0, r0 = 0.0; vec2 v = L(vec2(cos(a), sin(a)));
    for (int j = 1; j < 15; j++) {
      float t = float(j) / 14.0, r = p2 * t * sqrt(t);
      if (r0 > d) break;
      if (side(uv + v * r) != s) {
        for (int k = 0; k < 5; k++) { float m = (r0 + r) * 0.5; if (side(uv + v * m) != s) r = m; else r0 = m; }
        d = min(d, r); break;
      }
      r0 = r;
    }
  }
  float w = 0.5 + 0.5 * cos(d / p1 * TAU - p6), t = d / p2 * p5 + s * 0.5, b = 1.0 - p3;
  vec3 k = palette(p4, 1.0 - abs(mod(t, 2.0) - 1.0)) * smoothstep(b - 0.15, b + 0.2, w);
  return vec4(mix(k, o.rgb, p8), o.a);
}
