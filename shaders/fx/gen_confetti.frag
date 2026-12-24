//@ Confetti shapes | Generate
//@p Size | 0.04 0.4 0.13 | number | 0.004 1.6
//@p Hue | 0 1 0.5 | hue
//@p Hue spread | 0 1 1 | number | 0 10
//@p Background hue | 0 1 0.13 | hue
//@p Background color | 0 1 0.25
//@p Density | 0 1 0.8
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p0 + 40.0; vec3 v = hsv(vec3(p3, p4, 0.97));
  for (int y = -1; y < 2; y++) for (int x = -1; x < 2; x++) { vec2 i = floor(q) + vec2(float(x), float(y)), h = hash2(i + SEED), k = hash2(i + SEED + 8.0); if (k.x > p5) continue; vec2 d = rot(h.x * TAU) * (q - i - 0.2 - h * 0.6), a = abs(d); float s = floor(k.y * 5.0), e;
    if (s < 0.5) e = length(d) - 0.2; else if (s < 1.5) e = abs(length(d) - 0.2) - 0.05; else if (s < 2.5) e = max(a.x - 0.32, abs(d.y - 0.07 * sin(d.x * 20.0)) - 0.045); else if (s < 3.5) e = max(a.x * 0.866 + d.y * 0.5, -d.y) - 0.15; else e = min(max(a.x - 0.24, a.y - 0.05), max(a.y - 0.24, a.x - 0.05)); v = mix(v, hsv(vec3(fract(p1 + h.y * p2), 0.75, 0.95)), smoothstep(0.01, -0.01, e)); }
  return vec4(v, src(uv).a);
}
