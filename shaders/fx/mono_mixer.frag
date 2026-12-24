//@ Mono mixer | Color
//@p Red | -0.5 2 0.6 | number | -5 20
//@p Green | -0.5 2 0.5 | number | -2 20
//@p Blue | -0.5 2 -0.1 | number | -2 20
//@p Paper hue | 0 1 0.1 | hue
//@p Paper tint | 0 0.6 0.1 | number | 0 6
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv);
  float l = sat1(dot(c.rgb, uA.xyz) / max(p0 + p1 + p2, 0.4));
  return vec4(l * hsv(vec3(p3, p4, 1.0)), c.a);
}
