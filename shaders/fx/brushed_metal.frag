//@ Brushed metal | Texture
//@p Strength | 0 1 0.6 | number | 0 10
//@p Stroke length | 0.5 20 4 | log | 0.25 200
//@p Style | 0 1 0 | choice: Straight, Circular
//@p Angle | 0 180 0 | deg
//@p Desaturate | 0 1 0.6
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = rot(-p3) * C(uv); float r = length(p), a = atan(p.y, p.x); vec2 q = p2 < 0.5 ? vec2(p.x * p1, p.y * 450.0) : vec2(a * p1 * 1.5 + 9.0, r * 450.0);
  float n = noise(q + SEED) * 0.6 + noise(q * vec2(2.0, 0.45) + 40.0 + SEED) * 0.4, s = p2 < 0.5 ? 0.5 + 0.5 * cos(p.x * 3.0 + p.y) : 0.5 + 0.5 * cos(a * 4.0);
  vec3 v = mix(c.rgb, vec3(lum(c.rgb)) * vec3(0.96, 0.98, 1.03), p4); return vec4(v * (1.0 + (n - 0.5) * p0 * 1.1) * (1.0 + (s - 0.4) * p0 * 0.7), c.a);
}
