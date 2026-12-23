//@ Dust and scratches | Texture
//@p Scratches | 0 1 0.4
//@p Dust | 0 1 0.4
//@p Polarity | 0 1 0 | choice: Light, Dark
//@p Wear | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = C(uv); float k = 0.0;
  for (int i = 0; i < 7; i++) {
    float f = float(i); vec2 h = hash2(vec2(f, SEED)); vec2 q = rot((h.x - 0.5) * 0.7 + (f > 4.0 ? 1.4 : 0.0)) * p;
    float x = abs(q.x - (h.y - 0.5) * 1.6 + (noise(vec2(q.y * 3.0, f + SEED)) - 0.5) * 0.06);
    k += smoothstep(0.0022, 0.0004, x) * smoothstep(0.45, 0.6, noise(vec2(q.y * 5.0, f * 9.0 + SEED))) * p0;
  }
  k += smoothstep(0.83, 0.9, noise(p * 70.0 + seed2())) * p1 * step(0.5, noise(p * 9.0 + 5.0));
  k += smoothstep(0.55, 0.85, fbm(p * 4.0 + seed2())) * fbm(p * 60.0) * p3;
  return vec4(mix(c.rgb, vec3(p2 < 0.5 ? 0.95 : 0.05), sat1(k)), c.a);
}
