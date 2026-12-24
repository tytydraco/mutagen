//@ Flat color | Generate
//@p Color | F25C54 | color
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) { return vec4(rgb(p0), src(uv).a); }
