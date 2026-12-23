//@ HDR tone | Color
//@p Radius | 0.01 0.2 0.07
//@p Strength | 0 1.5 0.8
//@p Detail | 0 4 1.5
//@p Saturation | 0 2.5 1.3
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float l = max(lum(c.rgb), 0.01), b = lum(blr(uv).rgb);
  float t = pow(l, mix(1.0, 0.45 + b, p1)) + (l - b) * p2 * 0.5;
  // Past a point, more gain only turns near-black into blotches of color.
  vec3 v = c.rgb * min(t / l, 1.8); return vec4(mix(vec3(lum(v)), v, p3), c.a);
}
