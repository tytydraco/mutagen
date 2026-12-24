//@ Weave | Texture
//@p Thread size | 0.005 0.08 0.016 | log | 0.0005 0.8
//@p Relief | 0 1 0.6 | number | 0 10
//@p Pixelate | 0 1 0.8
//@p Rotation | 0 90 0 | deg
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = rot(p3) * C(uv) / p0, i = floor(q), f = fract(q) - 0.5;
  float o = mod(i.x + i.y, 2.0); vec2 g = o > 0.5 ? f : f.yx;
  vec4 c = mix(src(uv), src(U(rot(-p3) * (i + 0.5) * p0)), p2);
  float s = cos(g.x * PI) * (0.6 + 0.4 * cos(g.y * PI * 0.9));
  return vec4(c.rgb * mix(1.0, s * 1.35, p1), c.a);
}
