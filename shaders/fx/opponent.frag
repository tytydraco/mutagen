//@ Opponent colors | Color
//@p Warm to cool | -2 2 1 | number | -20 20
//@p Green to magenta | -2 2 -1 | number | -20 20
//@p Swap axes | 0 1 0
//@p Brightness from color | -1 1 0 | number | -4 4
#version 460 core
#include "lib.glsl"

vec4 fx(vec2 uv) {
  vec4 c = src(uv); float y = lum(c.rgb), u = c.b - y, v = c.r - y;
  vec2 q = mix(vec2(u, v), vec2(v, u), p2) * vec2(p0, p1); y += (abs(u) + abs(v)) * p3;
  return vec4(y + q.y, y - (0.0722 * q.x + 0.2126 * q.y) / 0.7152, y + q.x, c.a);
}
