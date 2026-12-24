//@ Plaid | Generate
//@p Size | 0.05 0.6 0.25 | number | 0.005 6
//@p Hue 1 | 0 1 0 | hue
//@p Hue 2 | 0 1 0.35 | hue
//@p Rotation | 0 90 0 | deg
//@p Twill | 0 1 0.5
//@p Darkness | 0 1 0.4
#version 460 core
#include "lib.glsl"

float bnd(float x) { x = fract(x); return step(0.12, x) * step(x, 0.42) * 0.6 + step(0.5, x) * step(x, 0.54) + step(0.64, x) * step(x, 0.9) * 0.35 + step(0.76, x) * step(x, 0.78) * 0.9; }
vec4 fx(vec2 uv) {
  vec2 q = rot(p3) * C(uv) / p0; float a = bnd(q.x), b = bnd(q.y), t = step(0.5, fract((q.x + q.y) * p0 * 60.0)); vec3 x = hsv(vec3(p1, 0.8, 0.8)), y = hsv(vec3(p2, 0.75, 0.4)); vec3 v = mix(mix(x, y, a), mix(x, y, b), mix(0.5, t, p4)); return vec4(v * (1.0 - p5 * 0.4 * (a + b)), src(uv).a);
}
