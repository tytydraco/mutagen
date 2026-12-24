//@ Color fold | Color
//@p Red folds | 0.5 6 2 | number | 0.05 60
//@p Green folds | 0.5 6 1.5 | number | 0.05 60
//@p Blue folds | 0.5 6 1 | number | 0.05 60
//@p Offset | 0 1 0 | number | 0 2
//@p Swap with brightness | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 v = mix(c.rgb, vec3(lum(c.rgb)), p4);
  return vec4(1.0 - abs(mod(v * uA.xyz + p3, 2.0) - 1.0), c.a);
}
