//@ Pop art grid | Layer
//@p Columns | 1 6 2 | int | 1 60
//@p Rows | 1 6 2 | int | 1 60
//@p Color change | 0 1 1 | number | 0 10
//@p Flat colors | 0 1 0.7
//@p Keep whole picture | 0 1 1 | choice: Continue across, Repeat each
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 g = vec2(p0, p1), i = floor(uv * g); vec4 c = src(p4 > 0.5 ? fract(uv * g) : uv); float n = i.x + i.y * p0, l = lum(c.rgb); vec2 h = hash2(vec2(n, SEED));
  vec3 a = hsv(vec3(h.x, 0.85, 0.35)), b = hsv(vec3(fract(h.x + 0.35 + h.y * 0.3), 0.85, 0.95)), d = hsv(vec3(fract(h.x + 0.7), 0.35, 1.0)); vec3 f = l < 0.33 ? a : l < 0.62 ? b : d; return vec4(mix(hueRot(c.rgb, h.x * TAU * p2), f, p3), c.a);
}
