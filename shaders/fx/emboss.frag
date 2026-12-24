//@ Emboss | Stylize
//@p Depth | 0.001 0.03 0.004 | log | 0.00025 0.3
//@p Angle | 0 360 135 | deg
//@p Strength | 0.5 8 2.5 | number | 0.25 80
//@p Keep color | 0 1 0.4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 d = L(vec2(cos(p1), sin(p1)) * p0); vec4 c = src(uv);
  float v = (lum(src(uv + d).rgb) - lum(src(uv - d).rgb)) * p2;
  return vec4(mix(vec3(0.5 + v * 0.5), c.rgb * (1.0 + v), p3), c.a);
}
