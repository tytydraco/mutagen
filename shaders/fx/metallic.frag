//@ Liquid metal | Stylize
//@p Smoothness | 0.001 0.04 0.01 | number | 0.001 0.4
//@p Height | 0.5 12 4 | number | 0.05 120
//@p Light angle | 0 360 120 | deg
//@p Shine | 0 2 1 | number | 0 20
//@p Keep color | 0 1 0.3
//@p Reflection bands | 0 6 2 | number | 0 60
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 d = L(vec2(max(p0 * 0.6, 1.5 / R()))); vec4 c = src(uv);
  float x = lum(blr(uv + vec2(d.x, 0)).rgb) - lum(blr(uv - vec2(d.x, 0)).rgb);
  float y = lum(blr(uv + vec2(0, d.y)).rgb) - lum(blr(uv - vec2(0, d.y)).rgb);
  vec3 n = normalize(vec3(-vec2(x, y) * p1 * 2.0, 1.0));
  vec3 l = normalize(vec3(cos(p2), sin(p2), 0.8));
  float df = max(dot(n, l), 0.0), sp = pow(max(dot(n, normalize(l + vec3(0, 0, 1))), 0.0), 40.0);
  float b = 0.5 + 0.5 * sin((n.x * 1.3 + n.y) * p5 * TAU + 1.0);
  vec3 m = mix(vec3(0.75, 0.78, 0.82), c.rgb * 1.3, p4) * (0.25 + 0.75 * df) * mix(1.0, 0.4 + b, min(p5, 1.0));
  return vec4(m + sp * p3, c.a);
}
