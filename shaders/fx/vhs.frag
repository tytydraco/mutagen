//@ VHS tape | Glitch
//@p Color bleed | 0 0.06 0.02 | number | 0 0.6
//@p Wobble | 0 0.05 0.006 | number | 0 0.5
//@p Noise | 0 1 0.35 | number | 0 10
//@p Tracking band | 0 1 0.4
//@p Saturation | 0 2.5 1.4 | number | 0 25
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float y = uv.y, b = smoothstep(0.08, 0.0, abs(y - hash1(SEED + 2.0))) * p3;
  float w = (noise(vec2(y * 40.0, SEED)) - 0.5) * p1 * 2.0 + (noise(vec2(y * 300.0, SEED)) - 0.5) * (p1 * 0.5 + b * 0.12);
  vec2 u = uv + vec2(w, 0); vec4 c = src(u); vec3 a = vec3(0.0);
  for (int i = 0; i < 12; i++) a += src(u - vec2((float(i) / 11.0 - 0.2) * p0 * 2.0, 0)).rgb / 12.0;
  vec3 v = lum(c.rgb) + (a - lum(a)) * p4;
  v += (hash(floor(uv * uRes.xy * vec2(400.0, 600.0) / R()) + SEED) - 0.5) * p2 * 0.35;
  v += step(0.985 - b * 0.15, noise(vec2(uv.x * 30.0, floor(y * 240.0) * 7.0 + SEED))) * b * 0.8;
  return vec4(v * 0.95 + 0.03, c.a);
}
