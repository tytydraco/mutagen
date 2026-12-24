//@ Rain on glass | Blur and light
//@p Drop size | 0.02 0.2 0.06 | log | 0.002 2
//@p Amount | 0 1 0.6
//@p Steam | 0.002 0.05 0.012 | number | 0.002 0.5
//@p Refraction | 0 1 0.6 | number | 0 10
//@blur 2 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv), o = vec2(0.0); float in1 = 0.0, hl = 0.0;
  for (int k = 0; k < 3; k++) {
    float s = p0 * (1.0 - float(k) * 0.28); vec2 q = p / s + float(k) * 7.3 + 60.0, i = floor(q), h = hash2(i + SEED + float(k) * 11.0);
    vec2 d = (fract(q) - 0.3 - h * 0.4) * vec2(1.0, 0.8); float r = 0.12 + 0.22 * hash(i + 3.0 + SEED), l = length(d);
    if (l < r && hash(i + 5.0 + SEED) < p1) { o = -d / r * p3 * s * 2.2; in1 = 1.0; hl = smoothstep(0.35, 0.1, length(d / r - vec2(-0.35, -0.4))) - smoothstep(0.75, 1.0, l / r) * 0.5; }
  }
  vec4 c = in1 > 0.5 ? src(uv + L(o)) : blr(uv); return vec4(mix(c.rgb * 0.92 + 0.06, c.rgb + hl * 0.45, in1), c.a);
}
