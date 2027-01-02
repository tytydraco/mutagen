//@ Neon streaks | Stylize
//@p Radius | 1 1500 400 | log | 0.1 6000
//@p Intensity | 0.01 100 1 | log | 0.001 1000
//@processor
#version 460 core
#include "lib.glsl"

// lib/engine/neon.dart does the work. This only holds the settings.
vec4 fx(vec2 uv) { return src(uv); }
