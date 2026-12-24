//@ Neon edges | Stylize
//@p Thickness | 0.001 0.015 0.003 | log
//@p Glow | 0.003 0.05 0.015 | number | 0.00075 0.5
//@p Brightness | 0.5 8 3 | number | 0.05 80
//@p Hue shift | 0 360 0 | deg
//@p Background | 0 1 0.15
//@blur 1 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 d = L(vec2(max(p0, 1.0 / R()))); vec4 c = src(uv);
  vec3 x = src(uv + vec2(d.x, 0)).rgb - src(uv - vec2(d.x, 0)).rgb, y = src(uv + vec2(0, d.y)).rgb - src(uv - vec2(0, d.y)).rgb;
  float e = length(x) + length(y);
  vec3 bx = blr(uv + vec2(p1, 0)).rgb - blr(uv - vec2(p1, 0)).rgb, by = blr(uv + vec2(0, p1)).rgb - blr(uv - vec2(0, p1)).rgb;
  float g = length(bx) + length(by);
  vec3 h = toHsv(c.rgb); vec3 k = hueRot(hsv(vec3(h.x, max(h.y, 0.75), 1.0)), p3);
  return vec4(c.rgb * p4 + k * (smoothstep(0.05, 0.6, e) + g * 0.35) * p2 * 0.6 + vec3(smoothstep(0.6, 1.4, e)) * 0.5, c.a);
}
