//@ Contour lines | Stylize
//@p Lines | 3 40 12 | number | 0.75 400
//@p Thickness | 0.5 5 1.5 | number | 0.125 50
//@p Smoothness | 0.001 0.04 0.01 | number | 0.001 0.4
//@p Style | 0 2 0 | choice: Dark on image, Light on black, Palette
//@p Palette | 0 9 1 | palette
//@blur 2 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 d = 1.0 / vec2(R() * uRes.xy / R());
  float l = lum(blr(uv).rgb) * p0;
  float g = length(vec2(lum(blr(uv + vec2(d.x, 0)).rgb) - lum(blr(uv - vec2(d.x, 0)).rgb), lum(blr(uv + vec2(0, d.y)).rgb) - lum(blr(uv - vec2(0, d.y)).rgb))) * p0 * 0.5;
  float w = p1 * R() / 700.0, k = 1.0 - smoothstep(w - 0.5, w + 0.7, abs(fract(l) - 0.5) / max(g, 0.004));
  k = 1.0 - smoothstep(w * 0.5, w * 0.5 + 1.0, abs(fract(l + 0.5) - 0.5) / max(g, 0.002));
  if (p3 < 0.5) return vec4(c.rgb * (1.0 - k), c.a);
  if (p3 < 1.5) return vec4(mix(c.rgb, vec3(1.0), 0.5) * k, c.a);
  return vec4(palette(p4, floor(l) / p0) * (1.0 - 0.7 * k), c.a);
}
