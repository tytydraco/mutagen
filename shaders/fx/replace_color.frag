//@ Replace a color | Color
//@p Find | E8607A | color
//@p Replace with | 2EC4B6 | color
//@p Range | 0.02 1 0.3
//@p Softness | 0 1 0.4
//@p Keep shading | 0 1 0.8
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 f = rgb(p0), t = rgb(p1);
  float d = length(c.rgb - f) / 1.732, k = 1.0 - smoothstep(p2 * (1.0 - p3), p2 * (1.0 + p3) + 0.002, d);
  vec3 v = mix(t, sat3(t + (lum(c.rgb) - lum(f))), p4);
  return vec4(mix(c.rgb, v, k), c.a);
}
