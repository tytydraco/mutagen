//@ Normal map | Color
//@p Detail | 0.001 0.04 0.004 | log | 0.001 0.4
//@p Strength | 0.2 12 3 | log | 0.02 120
//@p Up is | 0 1 0 | choice: Green, Purple
//@p Turn | 0 360 0 | deg
//@p Keep original | 0 1 0
#version 460 core
#include "lib.glsl"

// Which way the surface would face if brightness were height, as a color.
vec4 fx(vec2 uv) {
  vec4 c = src(uv); float e = max(p0, 1.0 / R());
  vec2 g = vec2(lum(src(uv + L(vec2(e, 0))).rgb) - lum(src(uv - L(vec2(e, 0))).rgb),
                lum(src(uv + L(vec2(0, e))).rgb) - lum(src(uv - L(vec2(0, e))).rgb));
  g = rot(p3) * vec2(-g.x, p2 < 0.5 ? g.y : -g.y);
  return vec4(mix(normalize(vec3(g * p1, 1.0)) * 0.5 + 0.5, c.rgb, p4), c.a);
}
