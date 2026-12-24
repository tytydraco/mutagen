//@ Glitter | Blur and light
//@p Size | 0.004 0.05 0.012 | log | 0.0004 0.5
//@p Amount | 0 1 0.4 | number | 0 2
//@p Bright areas only | 0 1 0.6
//@p Color | 0 1 0.3
//@p Star points | 0 1 0.6
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 v = c.rgb;
  for (int k = 0; k < 3; k++) {
    vec2 q = C(uv) / (p0 * (1.0 + float(k) * 0.8)) + 300.0 + float(k) * 9.1, i = floor(q), h = hash2(i + SEED), d = fract(q) - 0.3 - h * 0.4;
    float on = step(1.0 - p1 * 0.5, hash(i + SEED + 4.0)) * mix(1.0, smoothstep(0.35, 0.8, lum(c.rgb)), p2);
    float s = 0.012 / (dot(d, d) + 0.012) * smoothstep(0.3, 0.1, length(d)) + p4 * 0.004 / (abs(d.x * d.y) * 6.0 + 0.004) * smoothstep(0.3, 0.05, length(d));
    v += mix(vec3(1.0), hsv(vec3(h.x, 0.7, 1.0)), p3) * s * on;
  }
  return vec4(v, c.a);
}
