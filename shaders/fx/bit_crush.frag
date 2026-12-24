//@ Overflow | Glitch
//@p Gain | 1 12 2.5 | number | 0.1 120
//@p Red offset | 0 1 0
//@p Green offset | 0 1 0.1
//@p Blue offset | 0 1 0.2
//@p Mix | 0 1 1
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) { vec4 c = src(uv); return vec4(mix(c.rgb, fract(c.rgb * p0 * 0.999 + uA.yzw), p4), c.a); }
