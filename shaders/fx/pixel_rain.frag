//@ Pixel rain | Glitch
//@p Columns | 20 400 120 | log | 2 4000
//@p Fall | 0 1 0.35
//@p Tail fade | 0 1 0.3
//@p Chance | 0 1 0.6
//@p Bright only | 0 1 0.4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float x = floor(C(uv).x * p0 + 500.0), l = hash1(x + SEED) * p1, o = hash1(x * 1.7 + SEED + 9.0); vec4 c = src(uv); if (hash1(x * 2.3 + SEED + 4.0) > p3) return c;
  float h = fract(uv.y / max(l, 0.02) + o), y = uv.y - h * l; vec4 t = src(vec2(uv.x, y)); float k = (1.0 - h * p2) * mix(1.0, smoothstep(0.3, 0.6, lum(t.rgb)), p4); return vec4(mix(c.rgb, t.rgb, k), c.a);
}
