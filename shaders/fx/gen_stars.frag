//@ Star field | Generate
//@p Density | 5 80 25 | log | 0.5 800
//@p Brightness | 0.2 3 1.2 | number | 0.1 30
//@p Nebula | 0 1 0.6 | number | 0 10
//@p Nebula hue | 0 1 0.75 | hue
//@p Warp speed | 0 1 0 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float r = length(p); vec3 v = vec3(0.0);
  float n = fbm(p * 2.0 + seed2()), m = fbm(p * 3.0 + n * 2.0 + 9.0 + seed2());
  v += hsv(vec3(fract(p3 + (m - 0.5) * 0.4), 0.75, 1.0)) * pow(n * m * 2.2, 2.5) * p2 * 1.6;
  for (int k = 0; k < 3; k++) {
    vec2 w = vec2(atan(p.y, p.x) * 1.6, log(r + 0.01) * mix(1.0, 0.12, p4)), q = mix(p, w, step(0.01, p4)) * p0 * (1.0 + float(k) * 0.6) + 90.0, i = floor(q);
    vec2 h = hash2(i + SEED + float(k) * 7.0); float d = length(q - i - 0.2 - h * 0.6), b = pow(hash(i + SEED + 5.0), 8.0);
    v += mix(vec3(0.7, 0.8, 1.0), vec3(1.0, 0.85, 0.7), h.x) * b * p1 * 0.02 / (d * d + 0.008) * smoothstep(0.4, 0.1, d);
  }
  return vec4(v, src(uv).a);
}
