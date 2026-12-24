//@ Brightness to see-through | Layer
//@p Clear | 0 1 1 | choice: Dark parts, Bright parts
//@p Level | 0 1 0.6
//@p Softness | 0 1 0.3
//@p Amount | 0 1 1
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float w = p2 * 0.5 + 0.003, k = smoothstep(p1 - w, p1 + w, lum(c.rgb)); if (p0 < 0.5) k = 1.0 - k;
  return vec4(c.rgb, c.a * (1.0 - k * p3));
}
