//@ Chalk and charcoal | Stylize
//@p Stroke length | 0.005 0.06 0.02 | log | 0.0005 0.6
//@p Angle | 0 180 45 | deg
//@p Charcoal | 0 1 0.6
//@p Chalk | 0 1 0.6
//@p Paper hue | 0 1 0.08 | hue
//@p Paper tint | 0 1 0.15
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = rot(-p1) * C(uv); float n = noise(vec2(p.x / p0, p.y * 330.0) + SEED), m = noise(vec2(p.y / p0, p.x * 330.0) + SEED + 40.0);
  float l = lum(c.rgb), g = noise(C(uv) * 420.0); vec3 v = hsv(vec3(p4, p5, 0.62)) * (0.92 + 0.16 * g);
  v = mix(v, vec3(0.08), smoothstep(0.0, 0.25, (0.5 - l) * 1.6 + (n + g * 0.5 - 0.85) * 0.7) * p2 * 1.2); v = mix(v, vec3(0.98), sat1(smoothstep(0.0, 0.25, (l - 0.55) * 1.6 + (m + g * 0.5 - 0.85) * 0.7) * p3 * 1.2));
  return vec4(v, c.a);
}
