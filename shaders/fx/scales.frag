//@ Fish scales | Stylize
//@p Size | 0.015 0.2 0.05 | log | 0.0015 2
//@p Shading | 0 1 0.5 | number | 0 10
//@p Outline | 0 1 0.3
//@p Hue variation | 0 1 0.1 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 p = C(uv) / p0; vec4 c = src(uv); 
  for (int k = 2; k >= 0; k--) {
    float row = floor(p.y * 2.0) - float(k) + 1.0, x = p.x + mod(row, 2.0) * 0.5; vec2 ct = vec2(floor(x) + 0.5 - mod(row, 2.0) * 0.5, row * 0.5); float d = length(p - ct);
    if (d < 0.56 && p.y >= ct.y - 0.01) { c = src(U(ct * p0)); c.rgb = hueRot(c.rgb, (hash(ct * 2.0 + SEED + 90.0) - 0.5) * p3 * 4.0) * (1.0 - p1 * 0.6 * (1.0 - d / 0.56)); c.rgb *= 1.0 - p2 * smoothstep(0.48, 0.56, d); }
  }
  return c;
}
