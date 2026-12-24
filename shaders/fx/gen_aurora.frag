//@ Aurora | Generate
//@p Hue | 0 1 0.4 | hue
//@p Hue spread | 0 1 0.35 | number | 0 10
//@p Curtains | 1 6 3 | int
//@p Height | 0.1 1.2 0.6 | number | 0.01 12
//@p Brightness | 0.3 2 1 | number | 0.03 20
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); vec3 v = mix(vec3(0.01, 0.02, 0.07), vec3(0.03, 0.02, 0.12), uv.y);
  for (int i = 0; i < 6; i++) if (float(i) < p2) { float f = float(i), b = 0.25 - f * 0.12 + (fbm(vec2(p.x * 1.6 + f * 7.0, SEED + f)) - 0.5) * 0.7, h = (b - p.y) / p3; float r = 0.45 + 0.55 * noise(vec2(p.x * 45.0 + fbm(vec2(p.x * 4.0, f)) * 20.0, f + SEED));
    if (h > 0.0) v += hsv(vec3(fract(p0 + h * p1), 0.8, 1.0)) * exp(-h * 4.0) * smoothstep(0.0, 0.06, h) * r * p4 * 0.8; }
  return vec4(v + step(0.9975, hash(floor(p * 260.0) + SEED + 300.0)) * 0.6, src(uv).a);
}
