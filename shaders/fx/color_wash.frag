//@ Color wash | Color
//@p Color | FF7A59 | color
//@p Strength | 0 1 0.6
//@p Way | 0 3 0 | choice: Tint, Ink, Light, Paint
//@p Keep highlights | 0 1 0.2
//@p Keep shadows | 0 1 0.1
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 k = rgb(p0), v = k; float l = lum(c.rgb);
  if (p2 < 0.5) v = l < 0.5 ? k * l * 2.0 : mix(k, vec3(1.0), l * 2.0 - 1.0);
  if (p2 > 0.5 && p2 < 1.5) v = c.rgb * k;
  if (p2 > 1.5 && p2 < 2.5) v = 1.0 - (1.0 - c.rgb) * (1.0 - k);
  float a = p1 * (1.0 - p3 * smoothstep(0.6, 1.0, l)) * (1.0 - p4 * smoothstep(0.4, 0.0, l));
  return vec4(mix(c.rgb, v, a), c.a);
}
