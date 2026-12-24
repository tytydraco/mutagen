//@ CRT screen | Glitch
//@p Line size | 0.003 0.03 0.007 | log | 0.0003 0.3
//@p Scanlines | 0 1 0.5
//@p Color mask | 0 1 0.4
//@p Curvature | 0 1 0.3 | number | 0 10
//@p Glow | 0 1 0.4 | number | 0 10
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec2 q = uv * 2.0 - 1.0; q *= 1.0 + dot(q.yx, q.yx) * p3 * 0.12; vec2 u = q * 0.5 + 0.5;
  vec4 c = src(u), g = (src(u + L(vec2(0.006, 0))) + src(u - L(vec2(0.006, 0))) + src(u + L(vec2(0, 0.006)))) / 3.0;
  c.rgb += g.rgb * p4 * 0.5; vec2 f = C(u) / p0;
  c.rgb *= 1.0 - p1 * (0.5 + 0.5 * cos(f.y * TAU));
  float m = fract(f.x) * 3.0; vec3 k = vec3(m < 1.0 ? 1.0 : 0.3, m >= 1.0 && m < 2.0 ? 1.0 : 0.3, m >= 2.0 ? 1.0 : 0.3);
  c.rgb *= mix(vec3(1.0), k * 1.9, p2) * (1.0 + p1 * 0.4);
  vec2 e = smoothstep(vec2(1.0), vec2(0.985), abs(q)); return vec4(c.rgb * e.x * e.y, c.a);
}
