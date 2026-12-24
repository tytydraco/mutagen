//@ Tilt shift | Blur and light
//@p Blur | 0.004 0.06 0.018 | number | 0.004 0.6
//@p Position | 0 1 0.55
//@p Band | 0.02 0.5 0.15 | number | 0.02 1
//@p Angle | -90 90 0 | deg
//@p Saturation | 0.5 2 1.3 | number | 0.05 20
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float d = abs((rot(-p3) * (C(uv) - vec2(0.0, p1 - 0.5))).y);
  vec4 c = mix(src(uv), blr(uv), smoothstep(p2 * 0.5, p2 * 1.5 + 0.05, d));
  return vec4(mix(vec3(lum(c.rgb)), c.rgb, p4), c.a);
}
