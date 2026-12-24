//@ Engraving | Stylize
//@p Line spacing | 0.004 0.06 0.012 | log | 0.0004 0.6
//@p Angle | 0 180 45 | deg
//@p Wobble | 0 1 0.35 | number | 0 10
//@p Follow brightness | 0 1 0.5 | number | 0 10
//@p Ink hue | 0 1 0.6 | hue
//@p Ink color | 0 1 0.3
//@p Colored paper | 0 1 0
//@blur 0 0.6
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(-p1) * C(uv); vec4 c = src(uv); float l = lum(blr(uv).rgb);
  p.y += (noise(p * 6.0 + seed2()) - 0.5) * p2 * 0.15 + (l - 0.5) * p3 * p0 * 4.0;
  float t = abs(fract(p.y / p0) - 0.5) * 2.0, aa = 2.0 / (p0 * R());
  float k = smoothstep(l * 1.1 - aa, l * 1.1 + aa, t);
  return vec4(mix(hsv(vec3(p4, p5, p5 * 0.5)), mix(vec3(0.97), sat3(c.rgb + 0.25), p6), 1.0 - k), c.a);
}
