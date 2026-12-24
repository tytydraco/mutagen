//@ Broken JPEG | Glitch
//@p Block size | 0.01 0.1 0.03 | log | 0.001 1
//@p Crush | 0 1 0.6
//@p Color drift | 0 0.3 0.06 | number | 0 3
//@p Corruption | 0 1 0.25
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0, i = floor(q), f = fract(q); vec4 c = src(uv); float row = floor(i.y / 2.0);
  float bad = step(1.0 - p3, hash(vec2(row, SEED))); vec2 sh = (hash2(vec2(row, SEED + 3.0)) - 0.5) * bad;
  vec4 m = src(U((i + 0.5) * p0)); vec3 cr = src(U((i + 0.5) * p0) + (hash2(i + SEED) - 0.5) * p2 + sh * p2).rgb;
  float l = lum(src(uv + vec2(sh.x * 0.1, 0)).rgb), ml = lum(m.rgb), r = cos(f.x * PI * 4.0) * cos(f.y * PI * 3.0) * abs(l - ml) * 0.5;
  float n = 2.0 + (1.0 - p1) * 30.0, y = mix(l, floor((l + r) * n + 0.5) / n, p1);
  return vec4(y + (cr - lum(cr)) * (1.0 + bad * 2.0), c.a);
}
