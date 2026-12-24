//@ Cracked paint | Texture
//@p Cracks | 2 30 9 | log | 0.2 300
//@p Width | 0.005 0.15 0.035 | number | 0.00125 1.5
//@p Depth | 0 1 0.8 | number | 0 10
//@p Peeling | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 q = C(uv) * p0 + 70.0; q += (vec2(fbm(q * 1.3), fbm(q * 1.3 + 9.0)) - 0.5) * 0.7; float m = 9.0, n = 9.0; vec2 id = vec2(0.0);
  for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) { vec2 i = floor(q) + vec2(float(x), float(y)); float l = length(q - i - hash2(i + SEED)); if (l < m) { n = m; m = l; id = i; } else if (l < n) n = l; }
  float k = smoothstep(p1, p1 * 2.0 + 0.01, n - m), h = smoothstep(p1 * 2.0, p1 * 6.0 + 0.02, n - m); vec3 v = c.rgb * (0.85 + 0.15 * h);
  if (hash(id + SEED + 3.0) < p3 * 0.4) v = mix(v, vec3(0.8, 0.76, 0.7) * (0.8 + 0.3 * noise(q * 20.0)), 0.85); return vec4(v * mix(1.0 - p2, 1.0, k), c.a);
}
