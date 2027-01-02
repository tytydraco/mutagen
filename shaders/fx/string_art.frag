//@ String art | Stylize
//@p Spacing | 0.008 0.1 0.03 | log | 0.002 0.6
//@p Directions | 2 32 30 | int
//@p Darkness | 0.2 3 0.85 | number | 0.05 12
//@p Thread width | 0.01 0.4 0.05 | log | 0.002 1
//@p Smoothness | 0.002 0.1 0.02 | log | 0.002 0.5
//@p Thread | 14122A | color
//@p Paper | F5F0E6 | color
//@p Picture color | 0 1 0
//@blur 4 1
#version 460 core
#define BLUR
#include "lib.glsl"

// Straight threads in many directions, more of them where it is dark.
vec4 fx(vec2 uv) {
  vec2 c = C(uv); vec4 o = src(uv); float here = 1.0 - lum(blr(uv).rgb), ink = 0.0;
  for (int i = 0; i < 32; i++) if (float(i) < p1) {
    float f = float(i), a = f * PI / p1 + hash1(f + SEED) * 0.1; vec2 n = vec2(cos(a), sin(a)), t = vec2(-n.y, n.x);
    float x = dot(c, n) / p0, id = floor(x), off = hash(vec2(id + 300.0, f + SEED)) * 0.7 + 0.15, s = 0.0;
    float w = p3 * 0.5 + 0.35 / (R() * p0), d = abs(x - id - off);
    if (d > w * 2.0) continue;
    vec2 m = c - n * (x - id - off) * p0;
    for (int k = -2; k < 3; k++) s += 0.2 - 0.2 * lum(blr(U(m + t * float(k) * 0.07)).rgb);
    ink += step(hash(vec2(id + 305.0, f + 9.0 + SEED)), pow(s * 0.55 + here * 0.45, 1.7) * 1.1 * p2) * (1.0 - smoothstep(w * 0.4, w * 1.4, d));
  }
  return vec4(mix(rgb(p6), mix(rgb(p5), o.rgb, p7), 1.0 - exp(-ink * 1.2)), o.a);
}
