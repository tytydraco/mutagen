//@ Solid color | Generate
//@p Hue | 0 1 0.95 | hue
//@p Saturation | 0 1 0.7 | number | 0 4
//@p Brightness | 0 1 0.9
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) { return vec4(hsv(uA.xyz), src(uv).a); }
