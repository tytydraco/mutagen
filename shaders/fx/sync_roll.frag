//@ Lost sync | Glitch
//@p Slant | -2 2 0.4 | number | -20 20
//@p Roll | 0 1 0.2
//@p Curl | 0 1 0.3 | number | 0 10
//@p Bar | 0 1 0.6
//@p Ghost | 0 1 0.3
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  float y = fract(uv.y + p1), x = uv.x + (y - 0.5) * p0 + p2 * 0.3 * pow(1.0 - y, 8.0); vec2 u = vec2(fract(x), y); vec4 c = src(u);
  c.rgb = mix(c.rgb, max(c.rgb, src(vec2(fract(x - 0.05), y)).rgb * 0.8), p4); float b = min(smoothstep(0.0, 0.03, abs(u.x - 0.5) * -1.0 + 0.5), smoothstep(0.0, 0.025, min(y, 1.0 - y)));
  return vec4(c.rgb * mix(1.0, b, p3), c.a);
}
