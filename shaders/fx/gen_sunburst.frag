//@ Sunburst | Generate
//@p Rays | 3 60 16 | int | 3 600
//@p Twist | -4 4 0 | number | -40 40
//@p Center X | 0 1 0.5
//@p Center Y | 0 1 0.5
//@p Hue 1 | 0 1 0.08 | hue
//@p Hue 2 | 0 1 0.98 | hue
//@p Fade | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) - C(vec2(p2, p3)); float r = length(p), t = fract(atan(p.y, p.x) / TAU * p0 + r * p1);
  float aa = p0 / (max(r, 0.01) * TAU * R()), k = smoothstep(-aa, aa, abs(t - 0.5) - 0.25);
  return vec4(mix(hsv(vec3(p4, 0.65, 1.0)), hsv(vec3(p5, 0.8, 0.75)), k) * (1.0 - p6 * r), src(uv).a);
}
