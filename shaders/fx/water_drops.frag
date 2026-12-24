//@ Water drops | Texture
//@p Size | 0.03 0.4 0.12 | log | 0.003 4
//@p Coverage | 0.2 0.9 0.5
//@p Refraction | 0 0.2 0.06 | number | 0 2
//@p Shine | 0 1 0.7 | number | 0 10
#version 460 core
#include "lib.glsl"

float hgt(vec2 p) { return smoothstep(1.0 - p1, 1.15 - p1, noise(p / p0 * 1.5 + seed2()) * 0.8 + noise(p / p0 * 3.7 + 20.0 + seed2()) * 0.35); }
vec4 fx(vec2 uv) {
  vec2 p = C(uv); float e = 0.004, h = hgt(p); vec2 g = vec2(hgt(p + vec2(e, 0)) - hgt(p - vec2(e, 0)), hgt(p + vec2(0, e)) - hgt(p - vec2(0, e))) / (2.0 * e) * p0; vec4 c = src(uv - L(g * p2 * 0.35));
  vec3 n = normalize(vec3(-g * 0.4, 1.0)); float s = pow(max(dot(n, normalize(vec3(-0.5, -0.7, 1.0))), 0.0), 60.0) * step(0.02, h); return vec4(c.rgb * (1.0 + dot(g, vec2(0.12, 0.18)) * 0.5 * p3) + s * p3 * 0.8 * smoothstep(0.02, 0.2, length(g)), c.a);
}
