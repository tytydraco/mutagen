//@ Bit planes | Glitch
//@p Bit | 1 7 5 | int | 1 14
//@p Mode | 0 1 1 | choice: Mono, Per channel
//@p Mix original | 0 1 0
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) { vec4 c = src(uv); vec3 v = p1 < 0.5 ? vec3(lum(c.rgb)) : c.rgb; v = mod(floor(v * 255.0 / exp2(p0)), 2.0); return vec4(mix(v, c.rgb, p2), c.a); }
