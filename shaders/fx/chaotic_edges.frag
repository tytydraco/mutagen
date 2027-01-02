//@ Chaotic edges | Stylize
//@p Method | 0 5 0 | choice: Sobel, Prewitt, Gradient, Roberts, Differential, Laplace
//@p Amount | 1 10 2 | number | 0.05 200
//@p Line width | 0.0002 0.01 0.001 | log | 0.0001 0.3
//@p Overflow | 0 2 0 | choice: Clip, Wrap, Mirror
#version 460 core
#include "lib.glsl"

// Edges of each color channel on its own, so strong that fine grain shows as
// well. The methods and their strengths match the Edge tool of GIMP.
vec4 fx(vec2 uv) {
  vec2 d = L(vec2(max(p2, 1.0 / R()))); vec4 o = src(uv); vec3 c = o.rgb;
  // The neighbors, clockwise from the top left.
  vec3 a = src(uv + d * vec2(-1, -1)).rgb, b = src(uv + d * vec2(0, -1)).rgb, e = src(uv + d * vec2(1, -1)).rgb;
  vec3 f = src(uv + d * vec2(1, 0)).rgb, g = src(uv + d).rgb, h = src(uv + d * vec2(0, 1)).rgb;
  vec3 i = src(uv + d * vec2(-1, 1)).rgb, j = src(uv + d * vec2(-1, 0)).rgb;
  vec3 ring = a + b + e + f + g + h + i + j, x = vec3(0.0), y = vec3(0.0), v;
  if (p0 < 0.5) { x = e + 2.0 * f + g - a - 2.0 * j - i; y = i + 2.0 * h + g - a - 2.0 * b - e; }
  if (p0 > 1.5 && p0 < 2.5) { x = 4.0 * (c - f); y = 4.0 * (h - c); }
  if (p0 > 2.5 && p0 < 3.5) { x = 4.0 * (c - g); y = 4.0 * (f - h); }
  if (p0 > 3.5 && p0 < 4.5) { x = 2.0 * (c + h - f - g); y = 2.0 * (h + g - c - f); }
  v = sqrt((x * x + y * y) * p1);
  if (p0 > 0.5 && p0 < 1.5) {
    // Of the eight directions, the one with the darkest three in a row behind it.
    vec3 m = min(min(min(a + b + e, b + e + f), min(e + f + g, f + g + h)), min(min(g + h + i, h + i + j), min(i + j + a, j + a + b)));
    v = max(ring - 2.0 * c - 2.0 * m, 0.0) * p1;
  }
  if (p0 > 4.5) v = (ring - 8.0 * c) * p1;
  if (p3 > 0.5 && p3 < 1.5) v = fract(v);
  if (p3 > 1.5) v = 1.0 - abs(mod(v, 2.0) - 1.0);
  return vec4(clamp(v, 0.0, 1.0), o.a);
}
