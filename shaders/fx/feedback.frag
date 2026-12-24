//@ Feedback loop | Glitch
//@p Zoom | 0.85 1.15 1.04 | number | 0.085 11.5
//@p Spin | -20 20 3 | deg | -200 200
//@p Drift X | -0.1 0.1 0 | number | -1 1
//@p Drift Y | -0.1 0.1 0.01 | number | -1 1
//@p Hue drift | -0.2 0.2 0.04 | number | -2 2
//@p Mode | 0 3 0 | choice: Lighten, Difference, Darken, Average
//@passes 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv), s = src(U(rot(p1) * C(uv) / p0 + vec2(p2, p3))); s.rgb = hueRot(s.rgb, p4 * TAU);
  vec3 v = p5 < 0.5 ? max(c.rgb, s.rgb * 0.95) : p5 < 1.5 ? abs(c.rgb - s.rgb * 0.6) : p5 < 2.5 ? min(c.rgb, 1.0 - (1.0 - s.rgb) * 0.95) : (c.rgb + s.rgb) * 0.5;
  return vec4(v, c.a);
}
