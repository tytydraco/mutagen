//@ Fog | Blur and light
//@p Density | 0 1 0.5
//@p Height | 0 1 0.5 | number | 0 10
//@p Scale | 0.5 8 2 | log | 0.05 80
//@p Hue | 0 1 0.6 | hue
//@p Tint | 0 1 0.1
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 p = C(uv) * p2 * vec2(0.6, 1.4) + seed2(); float n = fbm(p + fbm(p * 1.7) * 1.2);
  float k = sat1(n * 1.7 * p0 * mix(1.0, smoothstep(0.0, 1.0, uv.y) * 1.8, p1));
  return vec4(mix(c.rgb, hsv(vec3(p3, p4, 0.95)), k), c.a);
}
