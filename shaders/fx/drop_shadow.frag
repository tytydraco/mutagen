//@ Cutout shadow | Layer
//@p Cutoff | 0.05 0.95 0.5
//@p Distance | 0 0.15 0.03 | number | 0 1.5
//@p Angle | 0 360 50 | deg
//@p Softness | 0.002 0.05 0.012
//@p Backdrop hue | 0 1 0.55 | hue
//@p Backdrop color | 0 1 0.6
//@p Keep | 0 1 0 | choice: Dark parts, Bright parts
//@blur 3 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float s = p6 < 0.5 ? -1.0 : 1.0, k = smoothstep(-0.02, 0.02, s * (lum(c.rgb) - p0)), h = smoothstep(-0.15, 0.15, s * (lum(blr(uv - L(vec2(cos(p2), sin(p2)) * p1)).rgb) - p0));
  return vec4(mix(hsv(vec3(p4, p5, 0.92)) * (1.0 - 0.65 * h), c.rgb, k), c.a);
}
