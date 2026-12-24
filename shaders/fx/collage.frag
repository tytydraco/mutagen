//@ Collage strips | Layer
//@p Strips | 2 30 8 | int | 2 300
//@p Angle | 0 180 0 | deg
//@p Zoom variety | 0 1 0.6 | number | 0 10
//@p Rotation variety | 0 1 0.2 | number | 0 10
//@p Color variety | 0 1 0.3 | number | 0 10
//@p Edge shadow | 0 1 0.5
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv); float t = ((rot(-p1) * p).x + 1.0) * p0 * 0.5, i = floor(t), f = fract(t); vec2 h = hash2(vec2(i, SEED)), k = hash2(vec2(i, SEED + 7.0));
  vec4 c = src(U(rot((h.x - 0.5) * p3 * 3.0) * p * exp((h.y - 0.6) * p2 * 1.8) + (k - 0.5) * p2)); return vec4(hueRot(c.rgb, (k.x - 0.5) * p4 * TAU) * (1.0 - p5 * 0.6 * smoothstep(0.12, 0.0, f)), c.a);
}
