//@ Random color mix | Color
//@p Strength | 0 1.5 0.7 | number | 0 15
//@p Keep contrast | 0 1 0.8
//@p Saturation | 0 2 1.1 | number | 0 20
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 v = c.rgb - 0.5;
  vec3 a = vec3(hash1(SEED + 1.0), hash1(SEED + 2.0), hash1(SEED + 3.0)) * 2.0 - 1.0;
  vec3 b = vec3(hash1(SEED + 4.0), hash1(SEED + 5.0), hash1(SEED + 6.0)) * 2.0 - 1.0;
  vec3 d = vec3(hash1(SEED + 7.0), hash1(SEED + 8.0), hash1(SEED + 9.0)) * 2.0 - 1.0;
  vec3 o = mix(v, vec3(dot(v, a), dot(v, b), dot(v, d)) * 1.6, p0) + 0.5;
  o += (lum(c.rgb) - lum(o)) * p1; return vec4(mix(vec3(lum(o)), o, p2), c.a);
}
