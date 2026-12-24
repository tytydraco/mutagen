//@ Frost | Texture
//@p Amount | 0 1 0.5
//@p Crystal size | 1 20 6 | log | 0.1 200
//@p Refraction | 0 0.1 0.03 | number | 0 1
//@p From edges | 0 1 0.8
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), q = p * p1 + seed2(); float v = 0.0, a = 0.6; for (int i = 0; i < 5; i++) { v += a * (1.0 - abs(noise(q) * 2.0 - 1.0)); q = rot(1.05) * q * 1.9 + v; a *= 0.55; }
  float d = mix(0.5, max(abs(uv.x - 0.5), abs(uv.y - 0.5)) * 2.0, p3), k = smoothstep(1.35 - p0, 1.75 - p0, d + v * 0.55); vec4 c = src(uv + L(vec2(v - 0.7, fract(v * 3.0) - 0.5) * p2 * k * 2.0));
  return vec4(mix(c.rgb, vec3(0.86, 0.94, 1.0), k * (0.35 + 0.5 * pow(sat1(v * 0.8), 3.0))), c.a);
}
