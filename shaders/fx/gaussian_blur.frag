//@ Gaussian blur | Blur and light
//@p Radius | 0.002 0.12 0.02 | log | 0.002 0.48
//@blur 0 1
#version 460 core
#define BLUR
#include "lib.glsl"

vec4 fx(vec2 uv) { return p0 > 0.0 ? blr(uv) : src(uv); }
