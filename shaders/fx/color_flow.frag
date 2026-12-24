//@ Flow along color | Distort
//@p Strength | 0 0.05 0.015 | number | 0 0.5
//@p Swirl | 0 1 1 | number | 0 10
//@p Smoothness | 0.004 0.06 0.015 | number | 0.004 0.6
//@blur 2 1
//@passes 10
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float e = max(p2 * 0.5, 2.0 / R()); vec2 g = vec2(lum(blr(uv + L(vec2(e, 0))).rgb) - lum(blr(uv - L(vec2(e, 0))).rgb), lum(blr(uv + L(vec2(0, e))).rgb) - lum(blr(uv - L(vec2(0, e))).rgb));
  float l = length(g); g = l > 0.0005 ? g / l * smoothstep(0.0, 0.06, l) : vec2(0.0);
  return src(uv + L(mix(g, vec2(-g.y, g.x), p1) * p0));
}
