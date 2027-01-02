//@ Color or brightness to see-through | Layer
//@p Color | FFE3A3 | color
//@p Range | 0.02 1 0.3
//@p Softness | 0 1 0.5
//@p Remove its tint | 0 1 0.5
//@p Clear the rest instead | 0 1 0 | choice: No, Yes
//@p Clear by | 0 1 0 | choice: Color, Brightness
//@p Brightness level | 0 1 0.6
//@p Amount | 0 1 1
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 f = rgb(p0);
  // By brightness, the bright parts go, or else the dark ones.
  float w = p2 * 0.5 + 0.003, a = p5 > 0.5
      ? 1.0 - smoothstep(p6 - w, p6 + w, lum(c.rgb))
      : smoothstep(p1 * (1.0 - p2), p1 * (1.0 + p2) + 0.002, length(c.rgb - f) / 1.732);
  // What is left of a half-clear pixel once the color is taken out of it.
  vec3 v = p4 > 0.5 || p5 > 0.5 ? c.rgb : mix(c.rgb, sat3((c.rgb - f * (1.0 - a)) / max(a, 0.05)), p3);
  return vec4(v, c.a * (1.0 - p7 * (p4 > 0.5 ? a : 1.0 - a)));
}
