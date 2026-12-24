//@ Soft color mesh | Generate
//@p Hue | 0 1 0.9 | hue
//@p Hue spread | 0 1 0.4 | number | 0 10
//@p Saturation | 0 1 0.65 | number | 0 10
//@p Points | 3 10 6 | int
//@p Softness | 1 6 2.5 | number | 0.1 60
//@p Warp | 0 1 0.3 | number | 0 4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); p += (vec2(noise(p * 3.0 + seed2()), noise(p * 3.0 + 9.0 + seed2())) - 0.5) * p5 * 0.8; vec3 v = vec3(0.0); float w = 0.0;
  for (int i = 0; i < 10; i++) if (float(i) < p3) { vec2 h = C(hash2(vec2(float(i) * 2.3, SEED))); float k = pow(length(p - h) + 0.03, -p4), c = hash1(float(i) + SEED + 11.0); v += hsv(vec3(fract(p0 + (c - 0.5) * p1 + 1.0), p2 * (0.6 + 0.4 * c), 0.7 + 0.3 * hash1(float(i) + SEED + 23.0))) * k; w += k; }
  return vec4(v / w, src(uv).a);
}
