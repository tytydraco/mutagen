//@ Star tiling | Generate
//@p Points | 4 12 8 | int | 4 48
//@p Tile size | 0.1 0.8 0.3 | number | 0.025 8
//@p Star depth | 0.2 0.9 0.5
//@p Line width | 0.01 0.2 0.05
//@p Hue 1 | 0 1 0.55 | hue
//@p Hue 2 | 0 1 0.1 | hue
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = C(uv) / p1, f = fract(q) - 0.5, g = fract(q + 0.5) - 0.5; float n = TAU / p0, v = 9.0;
  for (int k = 0; k < 2; k++) { vec2 z = k == 0 ? f : g; float r = length(z), a = abs(mod(atan(z.y, z.x), n) - n * 0.5); vec2 w = vec2(cos(a), sin(a)) * r; float e = 0.5 * cos(n * 0.5), d = dot(w - vec2(e, 0.0), normalize(vec2(sin(n * 0.5), -p2 * 0.6 + 1e-3))); v = min(v, abs(d)); if (k == 0) q = vec2(d, r); }
  float aa = 1.5 / (p1 * R()), l = smoothstep(p3 * 0.5 + aa, p3 * 0.5, v); return vec4(mix(q.x < 0.0 ? hsv(vec3(p4, 0.75, 0.6)) : hsv(vec3(p4, 0.55, 0.28)), hsv(vec3(p5, 0.5, 1.0)), l), src(uv).a);
}
