//@ Triangle mosaic | Stylize
//@p Size | 0.015 0.35 0.07 | log | 0.0015 3.5
//@p Shading | 0 1 0.2 | number | 0 10
//@p Rotation | 0 60 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = rot(p2) * C(uv) / p0;
  vec2 s = vec2(p.x + p.y * 0.57735, p.y * 1.1547);
  vec2 i = floor(s), f = fract(s); float up = step(f.y, f.x);
  vec2 ct = i + mix(vec2(1.0, 2.0), vec2(2.0, 1.0), up) / 3.0;
  vec2 q = vec2(ct.x - ct.y * 0.5, ct.y * 0.8660254) * p0;
  vec4 c = src(U(rot(-p2) * q));
  return vec4(c.rgb * (1.0 + (hash(i * 2.0 + up + SEED) - 0.5) * 2.0 * p1), c.a);
}
