//@ Neon horizon | Generate
//@p Horizon | 0.3 0.8 0.55
//@p Grid density | 3 30 12 | number | 0.3 300
//@p Sun size | 0 0.5 0.24 | number | 0 5
//@p Grid hue | 0 1 0.86 | hue
//@p Sky hue | 0 1 0.72 | hue
//@p Glow | 0 1 0.6 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float h = C(vec2(0.5, p0)).y, al = src(uv).a; vec3 g = hsv(vec3(p3, 0.75, 1.0));
  if (p.y < h) { float t = sat1((h - p.y) * 1.6); vec3 v = mix(hsv(vec3(fract(p4 + 0.13), 0.75, 0.75)), hsv(vec3(p4, 0.85, 0.12)), t); float r = length(p - vec2(0.0, h - p2 * 0.55)), b = (h - p.y) / max(p2, 0.01); float cut = b < 1.0 ? step(0.25 * (1.0 - b), fract(b * 6.0)) : 1.0;
    v = mix(v, mix(vec3(1.0, 0.3, 0.55), vec3(1.0, 0.88, 0.35), sat1(b / 1.5)), smoothstep(p2, p2 - 0.005, r) * cut); return vec4(v + g * p5 * exp(-(h - p.y) * 14.0) * 0.6, al); }
  float z = 0.25 / (p.y - h + 0.004); vec2 q = vec2(p.x * z * 2.0, z) * p1 * 0.28, f = abs(fract(q) - 0.5), w = vec2(z * p1 * 0.6, z * z * p1 * 1.2) * 2.0 / R(); vec2 l = smoothstep(0.5 - w - 0.03, vec2(0.5) - w * 0.3, f); return vec4(vec3(0.05, 0.01, 0.1) + g * (max(l.x, l.y) * exp(-z * 0.09) + p5 * exp(-(p.y - h) * 9.0) * 0.5), al);
}
