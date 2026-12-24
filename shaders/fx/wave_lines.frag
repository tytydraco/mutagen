//@ Joy lines | Stylize
//@p Lines | 10 120 45 | int | 10 1200
//@p Height | 0 4 1.8 | number | 0 40
//@p Thickness | 0.5 4 1.4 | number | 0.2 40
//@p Color | 0 1 0
//@p Invert | 0 1 0 | choice: Light on dark, Dark on light
//@p Smoothness | 0.001 0.03 0.008 | number | 0.001 0.3
//@blur 5 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float y = uv.y * p0, k = 0.0, w = p2 * uRes.y / 900.0, step1 = uRes.y / p0;
  for (int j = 0; j < 6; j++) {
    float i = floor(y) + float(j), h = lum(blr(vec2(uv.x, i / p0)).rgb) * p1, d = (y - (i - h)) * step1;
    if (d >= -w) { k = smoothstep(w + 0.8, w - 0.4, abs(d)); if (d > w) k = 0.0; if (h > 0.0 && d >= -w) { if (abs(d) <= w + 1.0) break; } }
  }
  vec3 v = mix(vec3(0.96), src(uv).rgb * 1.3 + 0.1, p3); return vec4(p4 < 0.5 ? v * k : mix(vec3(0.96), v * (p3 > 0.0 ? 0.8 : 0.05), k), c.a);
}
