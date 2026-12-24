//@ Stripes and checks | Generate
//@p Pattern | 0 3 0 | choice: Stripes, Checks, Dots, Zigzag
//@p Size | 0.01 0.4 0.08 | log | 0.0025 1.6
//@p Angle | 0 180 45 | deg
//@p Balance | 0.1 0.9 0.5
//@p Hue 1 | 0 1 0.95 | hue
//@p Hue 2 | 0 1 0.55 | hue
//@p Saturation | 0 1 0.7 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = rot(p2) * C(uv) / p1, f = fract(q), i = floor(q); float aa = 1.0 / (p1 * R()), t;
  if (p0 < 0.5) t = abs(f.x - 0.5) * 2.0 - p3;
  else if (p0 < 1.5) t = mod(i.x + i.y, 2.0) - 0.5;
  else if (p0 < 2.5) t = length(f - 0.5) * 1.6 - p3;
  else t = abs(fract(q.y + abs(f.x - 0.5)) - 0.5) * 2.0 - p3;
  return vec4(mix(hsv(vec3(p4, p6, 0.95)), hsv(vec3(p5, p6, 0.35)), smoothstep(-aa, aa, t)), src(uv).a);
}
