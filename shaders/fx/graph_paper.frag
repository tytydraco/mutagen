//@ Notebook paper | Texture
//@p Spacing | 0.02 0.2 0.05 | number | 0.01 0.8
//@p Style | 0 2 0 | choice: Grid, Lines, Dots
//@p Line strength | 0 1 0.6 | number | 0 10
//@p Paper showing | 0 1 0.35
//@p Line hue | 0 1 0.58 | hue
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec2 f = abs(fract(C(uv) / p0) - 0.5); float w = 1.3 / (p0 * R()) * max(R() / 900.0, 1.0); float k = p1 < 0.5 ? smoothstep(0.5 - w, 0.5 - w * 0.3, max(f.x, f.y)) : p1 < 1.5 ? smoothstep(0.5 - w, 0.5 - w * 0.3, f.y) : smoothstep(0.09, 0.05, length(0.5 - f));
  vec3 v = mix(c.rgb, c.rgb * 0.5 + 0.5, p3) * (1.0 - 0.06 * noise(C(uv) * 300.0)); return vec4(mix(v, hsv(vec3(p4, 0.5, 0.75)), k * p2), c.a);
}
