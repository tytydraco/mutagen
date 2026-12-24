//@ Film grain | Texture
//@p Amount | 0 1 0.25 | number | 0 10
//@p Size | 0.001 0.015 0.002 | log | 0.001 0.15
//@p Color | 0 1 0.2
//@p Shadows only | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 q = C(uv) / max(p1, 1.0 / R()) + 700.0;
  vec3 n = vec3(noise(q + SEED), noise(q + SEED + 91.0), noise(q + SEED + 173.0)) - 0.5; n = mix(vec3(n.x), n, p2);
  return vec4(c.rgb + n * p0 * mix(1.0, 1.0 - lum(c.rgb), p3), c.a);
}
