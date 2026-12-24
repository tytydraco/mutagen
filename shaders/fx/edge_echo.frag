//@ Edge echo | Glitch
//@p Repeats | 1 12 5 | int | 1 120
//@p Distance | 0.005 0.1 0.025 | number | 0.0005 1
//@p Direction | 0 360 45 | deg
//@p Hue travel | 0 2 0.8 | number | 0 20
//@p Background | 0 1 0.6
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); vec3 v = c.rgb * p4; vec2 d = L(vec2(cos(p2), sin(p2)) * p1), e = L(vec2(0.003 + 1.0 / R(), 0.0));
  for (int i = 0; i < 12; i++) if (float(i) < p0) { vec2 u = uv - d * float(i); float g = length(src(u + e).rgb - src(u - e).rgb) + length(src(u + e.yx * vec2(1.0, uRes.x / uRes.y)).rgb - src(u - e.yx * vec2(1.0, uRes.x / uRes.y)).rgb);
    v = max(v, hsv(vec3(fract(float(i) / p0 * p3 + 0.5), 0.8, 1.0)) * smoothstep(0.1, 0.5, g) * (1.0 - float(i) / p0 * 0.7)); }
  return vec4(v, c.a);
}
