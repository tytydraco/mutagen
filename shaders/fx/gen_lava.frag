//@ Lava lamp | Generate
//@p Blobs | 2 16 9 | int
//@p Size | 0.03 0.3 0.12
//@p Palette | 0 9 8 | palette
//@p Bands | 0 8 0 | int | 0 80
//@p Softness | 0 1 0.4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float v = 0.0; for (int i = 0; i < 16; i++) if (float(i) < p0) { vec2 h = C(hash2(vec2(float(i) * 1.7, SEED))); float s = p1 * (0.5 + hash1(float(i) + SEED + 3.0)); v += s * s / (dot(p - h, p - h) + 0.0005); }
  float t = smoothstep(1.0 - p4 * 0.9, 1.05 + p4 * 2.5, v); if (p3 > 0.5) t = floor(t * p3 + 0.5) / p3; return vec4(palette(p2, t), src(uv).a);
}
