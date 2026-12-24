//@ Split channel blur | Blur and light
//@p Radius | 0.003 0.1 0.02 | log | 0.003 1
//@p Red | 0 1 1
//@p Green | 0 1 0
//@p Blue | 0 1 0.5
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) { vec4 c = src(uv); return vec4(mix(c.rgb, blr(uv).rgb, uA.yzw), c.a); }
