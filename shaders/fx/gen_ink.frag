//@ Ink in water | Generate
//@p Scale | 0.5 6 1.5 | log | 0.05 60
//@p Billow | 0 6 3 | number | 0 60
//@p Hue | 0 1 0.6 | hue
//@p Hue change | 0 1 0.3 | number | 0 10
//@p Density | 0 1 0.55
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) * p0 + seed2(), a = vec2(fbm(p), fbm(p + 5.2)), b = vec2(fbm(p + p1 * a + 1.7), fbm(p + p1 * a + 9.2)); float n = fbm(p + p1 * b), k = smoothstep(0.75 - p4 * 0.6, 1.05 - p4 * 0.6, n + b.x * 0.35); return vec4(mix(vec3(0.97, 0.97, 0.95), hsv(vec3(fract(p2 + (a.y - 0.5) * p3 * 2.0 + 1.0), 0.8, 0.2 + 0.7 * b.y)), k), src(uv).a);
}
