//@ Circuit board | Generate
//@p Size | 0.03 0.3 0.08 | log | 0.003 1.2
//@p Track width | 0.04 0.3 0.12 | number | 0.004 1.2
//@p Board hue | 0 1 0.42 | hue
//@p Track hue | 0 1 0.13 | hue
//@p Pads | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0 + 50.0, i = floor(q), f = fract(q) - 0.5; float k = floor(hash(i + SEED) * 4.0), d;
  if (k < 0.5) d = min(abs(f.x), abs(f.y)); else if (k < 1.5) d = min(abs(f.x + f.y - 0.5), abs(f.x + f.y + 0.5)) * 0.707; else if (k < 2.5) d = min(abs(f.x - f.y - 0.5), abs(f.x - f.y + 0.5)) * 0.707; else d = min(abs(f.x), max(abs(f.y), 0.0));
  float w = p1 * 0.5, aa = 1.5 / (p0 * R()), t = smoothstep(w + aa, w, d), r = length(f), pad = step(hash(i + SEED + 5.0), p4 * 0.6) * step(k, 0.5); t = max(t, pad * smoothstep(0.3 + aa, 0.3, r)); t *= 1.0 - pad * smoothstep(0.12 + aa, 0.12, r);
  return vec4(mix(hsv(vec3(p2, 0.8, 0.25)) * (0.9 + 0.2 * noise(q * 3.0)), hsv(vec3(p3, 0.55, 0.95)), t), src(uv).a);
}
