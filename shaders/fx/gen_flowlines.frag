//@ Flow lines | Generate
//@p Scale | 0.5 8 1.8 | log | 0.05 80
//@p Lines | 5 80 28 | number | 0.5 800
//@p Swirl | 0 4 1.5 | number | 0 40
//@p Palette | 0 9 8 | palette
//@p Thickness | 0.1 0.9 0.4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * p0 + seed2(); float n = fbm(p + p2 * (vec2(noise(p * 1.3), noise(p * 1.3 + 7.0)) - 0.5)), t = n * p1, e = 0.004; vec2 q = p + vec2(e, 0), r = p + vec2(0, e);
  float g = length(vec2(noise(q) - noise(p), noise(r) - noise(p))) / e * p1 * p0 / R(), f = abs(fract(t) - 0.5) * 2.0, aa = min(g * 1.5 + 0.02, 0.5); return vec4(palette(p3, fract(floor(t) * 0.137 + 0.2)) * smoothstep(1.0 - p4 - aa, 1.0 - p4 + aa, f), src(uv).a);
}
