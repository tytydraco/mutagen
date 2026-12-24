//@ Color to see-through | Layer
//@p Color | FFE3A3 | color
//@p Range | 0.02 1 0.3
//@p Softness | 0 1 0.5
//@p Remove its tint | 0 1 0.5
//@p Clear the rest instead | 0 1 0 | choice: No, Yes
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 f = rgb(p0);
  float a = smoothstep(p1 * (1.0 - p2), p1 * (1.0 + p2) + 0.002, length(c.rgb - f) / 1.732);
  // What is left of a half-clear pixel once the color is taken out of it.
  vec3 v = p4 > 0.5 ? c.rgb : mix(c.rgb, sat3((c.rgb - f * (1.0 - a)) / max(a, 0.05)), p3);
  return vec4(v, c.a * (p4 > 0.5 ? 1.0 - a : a));
}
