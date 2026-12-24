//@ Truchet maze | Generate
//@p Size | 0.02 0.4 0.1 | log | 0.005 1.6
//@p Line width | 0.05 0.9 0.35
//@p Style | 0 1 0 | choice: Curves, Diagonals
//@p Hue | 0 1 0.13 | hue
//@p Background | 0 1 0.62 | hue
//@p Background brightness | 0 1 0.25
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0, i = floor(q), f = fract(q); if (hash(i + SEED) > 0.5) f.x = 1.0 - f.x;
  float d = p2 < 0.5 ? min(abs(length(f) - 0.5), abs(length(f - 1.0) - 0.5)) : min(abs(f.x + f.y - 1.0), min(f.x + f.y, 2.0 - f.x - f.y)) * 0.707;
  float aa = 1.0 / (p0 * R()), k = smoothstep(p1 * 0.5 + aa, p1 * 0.5 - aa, d);
  return vec4(mix(hsv(vec3(p4, 0.7, p5)), hsv(vec3(p3, 0.45, 1.0)), k), src(uv).a);
}
